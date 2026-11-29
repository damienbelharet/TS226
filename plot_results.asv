% PLOT_RESULTS  Trace sur un même graphique les TEB sauvegardés par main.m
% et enregistre la figure en PDF pour le rapport.
%
% Mode d'emploi : mettre dans « fichiers » les résultats à comparer
% (fichiers res_*.mat créés par main.m), choisir le nom du PDF, lancer.

close all
clear

%% Choix des résultats à tracer
fichiers   = {'res_2_3.mat', 'res_5_7.mat', 'res_13_15.mat', 'res_133_171.mat'}; % ex. partie 2.4
nom_figure = 'fig_memoire';            % nom du PDF créé (sans extension)

%% Courbe théorique non codée, sur toute la plage
EbN0dB_th = -2:0.1:10;                              % Eb/N0 en dB, pas fin pour une courbe lisse
Pb_th     = qfunc(sqrt(2*10.^(EbN0dB_th/10)));      % TEB théorique BPSK non codée

figure(1)
semilogy(EbN0dB_th, Pb_th, 'k--', 'LineWidth', 1.5, ...
         'DisplayName', 'BPSK non cod\''ee (th\''eorique)');   % courbe de référence
hold on

%% Une courbe par fichier + calcul du gain de codage à 1e-5
EbN0_nc = interp1(log10(Pb_th), EbN0dB_th, -5);     % Eb/N0 où le non codé passe sous 1e-5
fprintf('\n%-12s | %-8s | %-4s | %-10s | %-14s\n', 'Code', 'R', 'm', 'Gain (dB)', 'Debit Rx (Mo/s)');
for i = 1:length(fichiers)
    res = load(fichiers{i});                        % charge les résultats d'un code
    semilogy(res.EbN0dB, res.TEB, '-o', 'LineWidth', 1.5, 'MarkerSize', 4, ...
             'DisplayName', ['TEB ' res.nom_code]); % courbe simulée de ce code

    % Gain de codage : on cherche où la courbe passe sous 1e-5
    k = find(res.TEB > 0 & res.TEB < 1e-5, 1);      % premier point sous 1e-5
    if isempty(k) || k == 1
        gain = NaN;                                 % pas assez de points pour le calculer
    else
        x1 = res.EbN0dB(k-1); x2 = res.EbN0dB(k);   % les deux points qui encadrent 1e-5
        y1 = log10(res.TEB(k-1)); y2 = log10(res.TEB(k));
        EbN0_code = x1 + (-5 - y1) * (x2 - x1) / (y2 - y1); % interpolation en échelle log
        gain = EbN0_nc - EbN0_code;                 % différence avec le non codé
    end
    fprintf('%-12s | %8.4f | %4d | %10.2f | %14.3f\n', res.nom_code, res.R, res.m, ...
            gain, res.debitRX_tab(end));            % ligne du tableau de synthèse
end

%% Mise en forme
ylim([1e-6 1])
xlim([-2 10])
grid on
xlabel('$\frac{E_b}{N_0}$ en dB', 'Interpreter', 'latex', 'FontSize', 14)
ylabel('TEB', 'Interpreter', 'latex', 'FontSize', 14)
legend('Interpreter', 'latex', 'FontSize', 12, 'Location', 'southwest');

%% Enregistrement pour le rapport
exportgraphics(gcf, [nom_figure '.pdf'], 'ContentType', 'vector'); % PDF vectoriel pour Overleaf
fprintf('Figure enregistrée dans %s.pdf\n', nom_figure);