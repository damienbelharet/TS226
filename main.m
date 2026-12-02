clear
clc

%% Choix des codes à simuler
% -------------------------------------------------------------------------
% Mettre dans la liste les codes à simuler, ils seront lancés l'un après
% l'autre (pratique pour laisser tourner la nuit).
% Codes possibles : 'non code', '(2,3)', '(5,7)', '(13,15)', '(133,171)',
%                   '(1,5/7)', '(1,13/15)'
codes_a_simuler = {'non code','(2,3)','(5,7)','(13,15)','(133,171)','(1,5/7)','(1,13/15)'};
for iCode = 1:length(codes_a_simuler)
nom_code = codes_a_simuler{iCode};      % nom du code simulé dans ce tour

%% Paramètres
% -------------------------------------------------------------------------
K = 1024; % Nombre de bits de message

switch nom_code                         % treillis correspondant au code choisi
    case 'non code',  trellis = [];                             % pas de codage
    case '(2,3)',     trellis = poly2trellis(2, [2 3]);         % m = 1
    case '(5,7)',     trellis = poly2trellis(3, [5 7]);         % m = 2
    case '(13,15)',   trellis = poly2trellis(4, [13 15]);       % m = 3
    case '(133,171)', trellis = poly2trellis(7, [133 171]);     % m = 6
    case '(1,5/7)',   trellis = poly2trellis(3, [7 5], 7);      % m = 2, récursif
    case '(1,13/15)', trellis = poly2trellis(4, [15 13], 15);   % m = 3, récursif
    otherwise, error('Code inconnu : %s', nom_code);
end

if isempty(trellis)                     % cas non codé
    m  = 0;                             % pas de mémoire
    N  = K;                             % on envoie seulement les bits du message
else
    m  = log2(trellis.numStates);       % mémoire du code
    ns = log2(trellis.numOutputSymbols);% nombre de bits de sortie par section
    N  = ns*(K + m);                    % nombre de bits codés, treillis fermé compris
end

R = K/N; % Rendement de la communication

M = 2;   % Modulation BPSK <=> 2 symboles

EbN0dB_min  = -2;  % Minimum de EbN0 (consigne du sujet)
EbN0dB_max  = 10;  % Maximum de EbN0
EbN0dB_step = 0.5; % Pas de EbN0

nbrErreur  = 100;   % Nombre d'erreurs à observer avant de calculer un BER
nbrBitMax  = 100e6; % Nombre de bits max à simuler
TEBMin     = 3e-6;  % On s'arrête sous ce TEB (consigne du sujet)

EbN0dB  = EbN0dB_min:EbN0dB_step:EbN0dB_max;     % Points de EbN0 en dB à simuler
EbN0    = 10.^(EbN0dB/10);% Points de EbN0 à simuler
EsN0    = R*log2(M)*EbN0; % Points de EsN0
sigmaz2 = 1./(2 * EsN0);  % Variance de bruit pour chaque EbN0

%% Initialisation des vecteurs de résultats
TEP = zeros(1,length(EbN0dB));
TEB = zeros(1,length(EbN0dB));
debitTX_tab = zeros(1,length(EbN0dB)); % Débit d'encodage pour chaque EbN0
debitRX_tab = zeros(1,length(EbN0dB)); % Débit de décodage pour chaque EbN0

Pb_u = qfunc(sqrt(2*EbN0)); % Probabilité d'erreur non codée
Pe_u = 1-(1-Pb_u).^K;

%% Préparation de l'affichage
figure(iCode)
semilogy(EbN0dB,Pb_u,'--', 'LineWidth',1.5,'DisplayName','Pb (BPSK théorique)');
hold all
semilogy(EbN0dB,Pe_u,'--', 'LineWidth',1.5,'DisplayName','Pe (BPSK théorique)');
hTEB = semilogy(EbN0dB,TEB,'LineWidth',1.5,'XDataSource','EbN0dB', 'YDataSource','TEB', 'DisplayName','TEB Monte Carlo');
hTEP = semilogy(EbN0dB,TEP,'LineWidth',1.5,'XDataSource','EbN0dB', 'YDataSource','TEP', 'DisplayName','TEP Monte Carlo');
ylim([1e-6 1])
grid on
xlabel('$\frac{E_b}{N_0}$ en dB','Interpreter', 'latex', 'FontSize',14)
ylabel('TEB / TEP','Interpreter', 'latex', 'FontSize',14)
title(['Code ' nom_code])              % nom du code dans le titre de la figure
legend()

%% Préparation de l'affichage en console

fprintf('\nCode %s : K = %d, N = %d, R = %.4f\n', nom_code, K, N, R); % rappel du code simulé
line       =  '|------------|---------------|------------|------------|----------|----------|------------------|-------------------|--------------|\n';
msg_header =  '|  Eb/N0 dB  |    Bit nbr    |  Bit err   |  Pqt err   |   TEB    |   TEP    |     Debit Tx     |      Debit Rx     | Tps restant  |\n';
msgFormat  =  '|   %7.2f  |   %9d   |  %9d |  %9d | %2.2e | %2.2e |  %10.2f MO/s |   %10.2f MO/s |   %8.2f s |\n';
fprintf(line      );
fprintf(msg_header);
fprintf(line      );


%% Nom du fichier de résultats (un fichier par code, pour ne rien écraser)
nom_fichier = regexprep(nom_code, '[^0-9a-zA-Z]+', '_');      % '(133,171)' -> '_133_171_'
nom_fichier = regexprep(nom_fichier, '^_|_$', '');           % -> '133_171'
nom_fichier = ['res_' nom_fichier '.mat'];                   % -> 'res_133_171.mat'

%% Simulation
for iSNR = 1:length(EbN0dB)
    reverseStr = ''; % Pour affichage en console stat_erreur

    pqtNbr  = 0; % Nombre de paquets envoyés
    bitErr  = 0; % Nombre de bits faux
    pqtErr  = 0; % Nombre de paquets faux
    T_rx = 0;
    T_tx = 0;
    general_tic = tic;
    while (bitErr < nbrErreur && pqtNbr*K < nbrBitMax)
        pqtNbr = pqtNbr + 1;

        %% Emetteur
        tx_tic  = tic;                 % Mesure du débit d'encodage
        u       = randi([0,1],K,1);    % Génération du message aléatoire
        if isempty(trellis)
            c   = u;                   % Pas de codage
        else
            c   = cc_encode(u, trellis); % Encodage convolutif, treillis fermé
        end
        x       = 1-2*c;               % Modulation BPSK (0 -> +1, 1 -> -1)
        T_tx    = T_tx+toc(tx_tic);    % Mesure du débit d'encodage
        debitTX = pqtNbr*K/8/T_tx/1e6;

        %% Canal
        z = sqrt(sigmaz2(iSNR)) * randn(size(x)); % Génération du bruit blanc gaussien
        y = x + z;                          % Ajout du bruit blanc gaussien

        %% Recepteur
        rx_tic = tic;                  % Mesure du débit de décodage
        Lc      = 2*y/sigmaz2(iSNR);   % Démodulation (retourne des LLRs)
        if isempty(trellis)
            u_rec = double(Lc(1:K) < 0);       % Pas de code : décision bit par bit
        else
            u_rec = viterbi_decode(Lc, trellis); % Décodage de Viterbi
        end

        BE      = sum(u(:) ~= u_rec(:)); % Nombre de bits faux sur cette trame
        bitErr  = bitErr + BE;
        pqtErr  = pqtErr + double(BE>0);
        T_rx    = T_rx + toc(rx_tic);  % Mesure du débit de décodage
        debitRX = pqtNbr*K/8/T_rx/1e6;
        %% Affichage du résultat
        if mod(pqtNbr,100) == 1
            pct1 = bitErr/nbrErreur;
            pct2 = pqtNbr*K/nbrBitMax;
            pct  = max(pct1, pct2);

            display_str = sprintf(msgFormat,...
                EbN0dB(iSNR),               ... % EbN0 en dB
                pqtNbr*K,                   ... % Nombre de bits envoyés
                bitErr,                     ... % Nombre d'erreurs observées
                pqtErr,                     ... % Nombre d'erreurs observées
                bitErr/(pqtNbr*K),          ... % TEB
                pqtErr/pqtNbr,              ... % TEP
                debitTX,                    ... % Débit d'encodage
                debitRX,                    ... % Débit de décodage
                toc(general_tic)/pct*(1-pct)); % Temps restant
            lr = length(reverseStr);
            msg_sz =  fprintf([reverseStr, display_str]);
            reverseStr = repmat(sprintf('\b'), 1, msg_sz-lr);

            TEB(iSNR) = bitErr/(pqtNbr*K);
            TEP(iSNR) = pqtErr/pqtNbr;
            if isgraphics(hTEB)            % seulement si la figure est encore ouverte
                refreshdata(hTEB);
                refreshdata(hTEP);
            end
        end

    end

    display_str = sprintf(msgFormat, EbN0dB(iSNR), pqtNbr*K, bitErr, pqtErr, bitErr/(pqtNbr*K), pqtErr/pqtNbr, debitTX, debitRX, 0);
    fprintf(reverseStr);
    msg_sz =  fprintf(display_str);
    reverseStr = repmat(sprintf('\b'), 1, msg_sz);

    TEB(iSNR) = bitErr/(pqtNbr*K);
    TEP(iSNR) = pqtErr/pqtNbr;
    debitTX_tab(iSNR) = debitTX;       % On garde le débit d'encodage de ce point
    debitRX_tab(iSNR) = debitRX;       % On garde le débit de décodage de ce point
    if isgraphics(hTEB)                % seulement si la figure est encore ouverte
        refreshdata(hTEB);
        refreshdata(hTEP);
        drawnow limitrate
    end

    % Sauvegarde après chaque point : si Matlab plante ou si on arrête
    % avec Ctrl+C, les points déjà simulés ne sont pas perdus.
    S = struct('nom_code', nom_code, 'R', R, 'K', K, 'N', N, 'm', m); % infos sur le code
    S.EbN0dB      = EbN0dB(1:iSNR);      % points simulés jusqu'ici
    S.TEB         = TEB(1:iSNR);
    S.TEP         = TEP(1:iSNR);
    S.Pb_u        = Pb_u(1:iSNR);
    S.Pe_u        = Pe_u(1:iSNR);
    S.debitTX_tab = debitTX_tab(1:iSNR);
    S.debitRX_tab = debitRX_tab(1:iSNR);
    save(nom_fichier, '-struct', 'S');   % chaque champ devient une variable du .mat
    
    if TEB(iSNR) < TEBMin
        break
    end

end
fprintf(line      );

fprintf('Résultats sauvegardés dans %s\n', nom_fichier);

end % fin de la boucle sur les codes