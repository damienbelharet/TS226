% TEST_CC_ENCODE  Vérifie notre encodeur cc_encode.
%
%   Test 1 : exemple calculé à la main, code (7,5) non récursif.
%   Test 2 : exemple calculé à la main, code (1,5/7) récursif.
%   Test 3 : 100 messages aléatoires pour chaque code du TP, comparés à
%            l'encodeur de Matlab (convenc), qui sert de référence.
%
%   Chaque test affiche OK ou s'arrête sur une erreur.

clear; clc;

%% Test 1 : exemple à la main, code (7,5)
trellis = poly2trellis(3, [7 5]);                   % code (7,5) non récursif, m = 2
u = [1 1 0 1 0];                                    % message de l'exemple
c_attendu = [1 1 0 1 0 1 0 0 1 0 1 1 0 0];          % résultat calculé à la main (5 bits + 2 de fermeture)
c = cc_encode(u, trellis);                          % encodage avec notre fonction
assert(isequal(c(:), c_attendu(:)), 'Test 1 : mauvais mot de code pour (7,5)');  % on compare les deux
disp('Test 1 (7,5), exemple à la main : OK');

%% Test 2 : exemple à la main, code (1,5/7)
trellis = poly2trellis(3, [7 5], 7);                % code (1,5/7) récursif (3e argument = rétroaction 7)
c_attendu = [1 1 1 0 0 0 1 0 0 0 1 0 1 1];          % résultat calculé à la main (tableau corrigé du prof)
c = cc_encode(u, trellis);                          % encodage avec notre fonction
assert(isequal(c(:), c_attendu(:)), 'Test 2 : mauvais mot de code pour (1,5/7)');
disp('Test 2 (1,5/7), exemple à la main : OK');

%% Test 3 : comparaison avec convenc sur tous les codes du TP
% Liste des codes : {nom, treillis, récursif ?}
codes = { ...
    '(2,3)',      poly2trellis(2, [2 3]),         false; ...
    '(5,7)',      poly2trellis(3, [5 7]),         false; ...
    '(13,15)',    poly2trellis(4, [13 15]),       false; ...
    '(133,171)',  poly2trellis(7, [133 171]),     false; ...
    '(1,5/7)',    poly2trellis(3, [7 5], 7),      true;  ...
    '(1,13/15)',  poly2trellis(4, [15 13], 15),   true};

K = 1024;                                           % taille des messages, comme dans main.m
for i = 1:size(codes, 1)                            % pour chaque code de la liste
    nom      = codes{i, 1};                         % nom du code (pour l'affichage)
    trellis  = codes{i, 2};                         % son treillis
    recursif = codes{i, 3};                         % vrai si le code est récursif
    m = log2(trellis.numStates);                    % mémoire du code
    for essai = 1:100                               % 100 messages aléatoires
        u = randi([0 1], K, 1);                     % message aléatoire de K bits
        c = cc_encode(u, trellis);                  % notre encodage
        if ~recursif
            % Non récursif : fermer = ajouter m zéros, donc convenc doit
            % donner la même chose avec le message suivi de m zéros.
            c_ref = convenc([u; zeros(m, 1)], trellis);
            etat_final = 0;                         % pas besoin de le vérifier ici
        else
            % Récursif systématique : le 1er bit de chaque section est
            % le bit qui est entré (message puis bits de fermeture).
            % On redonne ces bits à convenc et on vérifie qu'il obtient le
            % même mot de code et qu'il finit bien dans l'état 0.
            b = c(1:2:end);                         % bits d'entrée lus sur la sortie systématique
            [c_ref, etat_final] = convenc(b(:), trellis);
        end
        assert(isequal(c(:), c_ref(:)), ['Test 3 : différence avec convenc pour ' nom]);
        assert(etat_final == 0, ['Test 3 : treillis pas fermé pour ' nom]);
    end
    fprintf('Test 3 %-10s : 100 messages identiques à convenc : OK\n', nom);
end