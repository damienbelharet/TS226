function u_hat = viterbi_decode(y, trellis)
% VITERBI_DECODE  Décodage de Viterbi d'un code convolutif, treillis fermé.
%
%   u_hat = viterbi_decode(y, trellis)
%
%   y       : valeurs reçues (y ou LLR Lc), vecteur de taille ns*(K+m)
%   trellis : structure créée par poly2trellis (la même qu'à l'encodage)
%   u_hat   : message estimé, vecteur colonne de K bits
%
%   Principe : on cherche le chemin du treillis (= le mot de code c) qui
%   minimise la somme des y aux positions où c vaut 1 (critère ML en BPSK).
%   Pour chaque état et chaque instant, on ne garde que le meilleur chemin
%   qui y arrive (le survivant), puis on remonte depuis l'état 0 final.

    %% Paramètres du code
    S  = trellis.numStates;                % nombre d'états (2^m)
    m  = log2(S);                          % mémoire du code
    ns = log2(trellis.numOutputSymbols);   % nombre de bits de sortie par section
    y  = y(:);                             % on travaille en colonne
    L  = length(y) / ns;                   % nombre de sections du treillis
    K  = L - m;                            % nombre de bits du message

    %% Préparation : les prédécesseurs de chaque état
    % Chaque état t peut être atteint par exactement 2 branches (s, b).
    % On les range pour pouvoir traiter tous les états d'un coup.
    predS   = zeros(S, 2);                 % état de départ de chaque branche (indice Matlab, de 1 à S)
    predB   = zeros(S, 2);                 % bit d'entrée de chaque branche
    predOut = zeros(S, 2);                 % sortie de chaque branche (entier)
    nb      = zeros(S, 1);                 % nombre de branches déjà rangées pour chaque état
    for s = 0:S-1                          % pour chaque état de départ
        for b = 0:1                        % pour chaque bit d'entrée
            t = trellis.nextStates(s+1, b+1) + 1;          % état d'arrivée (indice Matlab)
            nb(t) = nb(t) + 1;                             % une branche de plus arrive en t
            predS(t, nb(t))   = s + 1;                     % on note d'où elle vient
            predB(t, nb(t))   = b;                         % avec quel bit
            predOut(t, nb(t)) = trellis.outputs(s+1, b+1); % et ce qu'elle émet
        end
    end
    assert(all(nb == 2), 'viterbi_decode : chaque état doit avoir 2 prédécesseurs');

    % Bits de chaque sortie possible : ligne o+1 = les ns bits de l'entier o
    sorties = 0:2^ns-1;                                    % toutes les sorties possibles
    bitsSortie = zeros(2^ns, ns);                          % une ligne par sortie
    for k = 1:ns
        bitsSortie(:, k) = bitget(sorties, ns-k+1);        % bit k (poids fort en premier)
    end

    %% Initialisation des métriques
    J = inf(S, L+1);                       % J(s, n) = meilleur coût pour arriver en s à l'instant n-1
    J(1, 1) = 0;                           % on part de l'état 0 (coût nul), les autres sont impossibles
    choix = zeros(S, L, 'uint8');          % pour chaque état et instant : quelle branche a gagné (1 ou 2)

    %% Parcours du treillis (Add - Compare - Select)
    for n = 1:L
        yn = y((n-1)*ns+1 : n*ns);         % les ns valeurs reçues de la section n
        metSortie = bitsSortie * yn;       % métrique de chaque sortie : somme des y où le bit vaut 1
        Jn = J(:, n);                      % coûts à l'instant précédent
        % Add : coût des 2 chemins qui arrivent dans chaque état
        cand = Jn(predS) + metSortie(predOut + 1);         % matrice S x 2
        % Compare + Select : on garde le meilleur des 2
        [J(:, n+1), choix(:, n)] = min(cand, [], 2);
    end

    %% Remontée (traceback) depuis l'état 0 final (treillis fermé)
    bits = zeros(L, 1);                    % bits d'entrée retrouvés (message + fermeture)
    s = 1;                                 % état 0 à la fin (indice Matlab 1)
    for n = L:-1:1
        k = choix(s, n);                   % branche gagnante qui arrive en s à l'instant n
        bits(n) = predB(s, k);             % bit qui a été envoyé sur cette branche
        s = predS(s, k);                   % on recule vers l'état précédent
    end

    u_hat = bits(1:K);                     % on garde le message, pas les bits de fermeture
end