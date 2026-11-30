% TEST_VITERBI_DECODE  Vérifie notre décodeur viterbi_decode.
%
%   Test 1 : exemple à la main, code (7,5), sans bruit.
%   Test 2 : sans bruit, 50 messages aléatoires pour chaque code du TP :
%            on doit retrouver exactement le message.
%   Test 3 : avec bruit, 20 trames par code : notre décodeur doit donner
%            exactement le même message que le décodeur de Matlab (vitdec),
%            qui sert de référence.
%
%   Chaque test affiche OK ou s'arrête sur une erreur.

clear; clc;

%% Test 1 : exemple à la main, code (7,5), sans bruit
trellis = poly2trellis(3, [7 5]);                   % code (7,5) non récursif, m = 2
u = [1 1 0 1 0]';                                   % message de l'exemple
c = [1 1 0 1 0 1 0 0 1 0 1 1 0 0]';                 % son mot de code (calculé à la main, voir test_cc_encode)
y = 1 - 2*c;                                        % BPSK sans bruit : bit 0 -> +1, bit 1 -> -1
u_hat = viterbi_decode(y, trellis);                 % décodage avec notre fonction
assert(isequal(u_hat(:), u), 'Test 1 : mauvais message décodé pour (7,5)');
disp('Test 1 (7,5), exemple à la main sans bruit : OK');

%% Liste des codes du TP : {nom, treillis}
codes = { ...
    '(2,3)',      poly2trellis(2, [2 3]);        ...
    '(5,7)',      poly2trellis(3, [5 7]);        ...
    '(13,15)',    poly2trellis(4, [13 15]);      ...
    '(133,171)',  poly2trellis(7, [133 171]);    ...
    '(1,5/7)',    poly2trellis(3, [7 5], 7);     ...
    '(1,15/13)',  poly2trellis(4, [13 15], 13)};

K = 1024;                                           % taille des messages, comme dans main.m

%% Test 2 : sans bruit, tous les codes
for i = 1:size(codes, 1)                            % pour chaque code de la liste
    nom = codes{i, 1};                              % nom du code (pour l'affichage)
    trellis = codes{i, 2};                          % son treillis
    for essai = 1:50                                % 50 messages aléatoires
        u = randi([0 1], K, 1);                     % message aléatoire de K bits
        y = 1 - 2*cc_encode(u, trellis);            % encodage puis BPSK, sans bruit
        u_hat = viterbi_decode(y, trellis);         % décodage
        assert(isequal(u_hat(:), u), ['Test 2 : message mal décodé sans bruit pour ' nom]);
    end
    fprintf('Test 2 %-10s : 50 messages retrouvés sans bruit : OK\n', nom);
end

%% Test 3 : avec bruit, comparaison avec vitdec
EbN0dB = 2;                                         % niveau de bruit assez fort pour avoir des erreurs
for i = 1:size(codes, 1)
    nom = codes{i, 1};
    trellis = codes{i, 2};
    m  = log2(trellis.numStates);                   % mémoire du code
    ns = log2(trellis.numOutputSymbols);            % bits de sortie par section
    L  = K + m;                                     % nombre de sections (treillis fermé)
    R  = K / (ns*L);                                % rendement
    sigma2 = 1 / (2*R*10^(EbN0dB/10));              % variance du bruit (même formule que main.m)
    nbErreursCanal = 0;                             % bits faux avant décodage (pour info)
    nbErreursDec   = 0;                             % bits faux après décodage (pour info)
    for essai = 1:20                                % 20 trames bruitées
        u = randi([0 1], K, 1);                     % message aléatoire
        c = cc_encode(u, trellis);                  % encodage
        y = (1 - 2*c(:)) + sqrt(sigma2)*randn(ns*L, 1);   % BPSK + bruit gaussien
        u_hat = viterbi_decode(y, trellis);         % notre décodeur
        % Décodeur de Matlab :
        %   'term'    : le treillis part de l'état 0 et finit dans l'état 0
        %   'unquant' : entrée souple, +1 = bit 0 et -1 = bit 1 (comme notre BPSK)
        %   L         : profondeur de remontée = toute la trame (vrai décodeur ML)
        % Il rend les L bits d'entrée (message + fermeture) : on garde les K premiers.
        u_ref = vitdec(y, trellis, L, 'term', 'unquant');
        assert(isequal(u_hat(:), u_ref(1:K)), ['Test 3 : différence avec vitdec pour ' nom]);
        nbErreursCanal = nbErreursCanal + sum((y < 0) ~= c(:));   % décision dure sur y
        nbErreursDec   = nbErreursDec   + sum(u_hat(:) ~= u);     % erreurs restantes
    end
    fprintf('Test 3 %-10s : 20 trames identiques à vitdec : OK (bits faux : %d avant décodage, %d après)\n', ...
            nom, nbErreursCanal, nbErreursDec);
end