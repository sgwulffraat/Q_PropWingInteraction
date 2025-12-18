function [ minw, pitch, smeared_thickness, stiffener_E, skin_E, skin_t, TotSkinWeight, TotStringWeight ] = GenerateStiffenedPanel( loads, a, b, networks )
% Creates a stiffened panel with length a and width b. Plies are made from
% UDMaterial and FabricMaterial.
% The loads structure should specify the Nx and Nxy loads to which the
% panel is subjected

    %% Initialization
    minstiff = floor(b / 0.3) + 1;
    maxstiff = floor(b / 0.12) + 1; % 0.12 is minimum stiffener spacing for low cost
    numStiff = minstiff:maxstiff;
        
    Dstiff = b ./ (numStiff - 1);
    
    numLC = length(loads.Nxy);
           
    %% Generate skin panel laminate      
    plateweights = NaN(1, length(Dstiff));
    platethick = NaN(1, length(Dstiff));
    plateEmods = NaN(1, length(Dstiff));
    
    scaling = networks.scalingplate;
%     tPlate = tic;
    for i = 1:length(Dstiff)
        % Inputs for panels
        pressure_set = repmat(loads.p/1000, numLC,1); % pressure already includes safety factor (see run.m)
        pressure_set(loads.Hoop' <= 0) = 0;
        
        inputPanel = [repmat(a,numLC,1) ...
            repmat(Dstiff(i), numLC,1) ...
            loads.Nxy'/1000 ...
            pressure_set ... 
            loads.Hoop'/1000];
        
        ranges = diff(scaling);

        inputPanel2 = inputPanel - repmat(scaling(1,4:end),numLC,1);
        inputPanel_nondim = inputPanel2 ./ (repmat(ranges(1,4:end),numLC,1));
        
        if any(inputPanel_nondim(:) > 1)
            fprintf('Too large input value for stiffened panel!\n')
        end
        if any(inputPanel_nondim(:) < 0)
            fprintf('Too small input value for stiffened panel!\n')
        end

        % Stringer Neural Networks
        panel_w = sim(networks.plateW, inputPanel_nondim')';
        panel_t = sim(networks.platet, inputPanel_nondim')';
        panel_E = sim(networks.plateE, inputPanel_nondim')';
        
        w_dim = panel_w*ranges(1,1)+scaling(1,1);
        t_dim = panel_t*ranges(1,2)+scaling(1,2);
        E_dim = panel_E*ranges(1,3)+scaling(1,3);

        % Neural network can return negative result values, which should
        % not be possible (but extrapolation appears to be an issue). Put
        % the values where this happens to 0, since the maximum weight will
        % be used.
        if any(w_dim <= 0)
            fprintf('May not happen anymore for panel\n')
            w_dim(panel_w <= 0) = 0;
            t_dim(panel_w <= 0) = 0;
            E_dim(panel_w <= 0) = 0;
        end
        if any(t_dim <= 0)
            fprintf('Aargh panel t < 0\n')
            w_dim(panel_t <= 0) = 0;
            t_dim(panel_t <= 0) = 0;
            E_dim(panel_t <= 0) = 0;
        end
                
        [maxW, imax] = max(w_dim);
        
        if maxW == 0
            error('No panel could be made...')
        end
        
        plateweights(i) = maxW;
        platethick(i) = t_dim(imax);
        plateEmods(i) = E_dim(imax);
    end
    %% Create stringer
    
    FtotTens = loads.NxTens * b;
    FtotComp = loads.NxComp * b;
        
    totalweights = NaN(1, length(Dstiff));
    areas = NaN(1, length(Dstiff));
    EAs = NaN(1, length(Dstiff));
    totalskin = NaN(1, length(Dstiff));
    totalstringer = NaN(1, length(Dstiff));
    
    scaling_stringer = networks.scalingstringer;

    for i=1:length(Dstiff)
        Nstiff = numStiff(i);
        StiffNxTens = abs(FtotTens / Nstiff);
        StiffNxComp = abs(FtotComp / Nstiff);
        
        % Inputs for stringers
        inputStringer = [a ...
            max(StiffNxTens)/1000 ...
            max(StiffNxComp)/1000];

        ranges = diff(scaling_stringer);

        inputStringer2 = inputStringer - scaling_stringer(1,4:end);
        inputStringer_nondim = inputStringer2 ./ ranges(1,4:end);
        
        if any(inputStringer_nondim(:) > 1)
            fprintf('Too large input value for stringer!\n')
        end
        if any(inputStringer_nondim(:) < 0)
            fprintf('Too small input value for stringer!\n')
        end

        % Stringer Neural Networks
        stiff_w = sim(networks.stringerW, inputStringer_nondim')';
        stiff_EA = sim(networks.stringerEA, inputStringer_nondim')';
        stiff_A = sim(networks.stringerA, inputStringer_nondim')';
        
        w_dim = stiff_w*ranges(1,1)+scaling_stringer(1,1);
        EA_dim = stiff_EA*ranges(1,2)+scaling_stringer(1,2);
        A_dim = stiff_A*ranges(1,3)+scaling_stringer(1,3);
        
        % Neural network can return negative result values, which should
        % not be possible (but extrapolation appears to be an issue). Put
        % the values where this happens to 0, since the maximum weight will
        % be used.
        if stiff_w < 0
            fprintf('May not happen\n')
            w_dim = 0;
            EA_dim = 0;
            A_dim = 0;
        end
        if stiff_A < 0
            fprintf('May not happen also\n')
            w_dim = 0;
            EA_dim = 0;
            A_dim = 0;
        end

%         [maxW, imax] = max(w_dim);
        maxW = w_dim;
        if w_dim == 0
            fprintf('Can not happen\n')
            maxW = scaling_stringer(1,1);
            imax = 1;
            EA_dim = scaling_stringer(1,2);
            A_dim = scaling_stringer(1,3);
        end
        
        totalweights(i) = plateweights(i)*(Nstiff - 1) + Nstiff * maxW;
        totalskin(i) = plateweights(i)*(Nstiff - 1);
        totalstringer(i) = Nstiff * maxW;
        
        areas(i) = A_dim;
        EAs(i) = EA_dim;
    end
%     fprintf('Stringer generation took: %f s\n', toc(tString))
    %% Post-processing
    
    [minw, i] = min(totalweights);
    %fprintf('Lowest weight panel: %f kg \n', minw);
    %fprintf('Dstiff = %f m and NumStiff = %d \n', Dstiff(i), numStiff(i));  
    pitch = Dstiff(i);
    
    %stringer = stringerarray{i};
    skin_E = plateEmods(i);
    skin_t = platethick(i);
    
%     mat = [131e9 11.7e9 4.5e9 0.30 0.19e-3 1609];
%     [~, ~, ~, ~, ~, ~, ~, ~, ~, ~, ~, ~, EAeq, A] = ...
%               Stringers.getStringerProps(stringer.shape,stringer.bs,...
%               stringer.layup1,stringer.layup2,stringer.layup3,mat,0);
    
    smeared_thickness = (numStiff(i)*areas(i))/b;
    stiffener_E = EAs(i) / areas(i);
    
    TotSkinWeight = totalskin(i);
    TotStringWeight = totalstringer(i);
    
end