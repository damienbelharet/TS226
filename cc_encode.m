function c = cc_encode(u, trellis)
    m  = log2(trellis.numStates); % mémoire = nombre de registres
    ns = log2(trellis.numOutputSymbols); % nombre de bits de sortie par section
    K  = length(u); % nombre de bits du message
    L  = K + m; % nombre de sections avec fermeture
    c  = zeros(1, ns*L); % mot de code
    s  = 0; % état initial = 0

    for n = 1:L
        if n <= K
            b = u(n); % on envoie le bit du message
        else
            %on choisit le bit qui mène vers l'état floor(s/2) on veut que
            %le premier r1 soit 0 donc il faut que ce soit état 0 ou 1.
            %C'est pour cela qu'on fait floor(s/2) qui vaut soit 0 ou 1.
    
            if trellis.nextStates(s+1, 1) == floor(s/2) % Si l'étape d'après ne vaut pas 0 ou 1 alors on envoie le bit b = 1
                b = 0;
            else
                b = 1;
            end
        end

        sortie = trellis.outputs(s+1, b+1);  % sortie (entier)

        % on remplie notre mot de code. bitget fait dans l'odre inverse. pour ns = 2 on aura [2 1] c'est bien l'ordre des bits.
        % Pas fou à % reformuler plus % tard
        c((n-1)*ns+1 : n*ns) = bitget(sortie, ns:-1:1);
                                                        
    
        s = trellis.nextStates(s+1, b+1); % on passe au prochain état
    end
end