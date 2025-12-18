function [SecondaryWeight] = SecondaryWeightEstimation(Input,Model,PrimaryWeight)

% disp('Starting Secondary Weight Estimation')
% tic

if Input.Variables.Torenbeek == 0
    Wtot = 10.147*(2*PrimaryWeight)^0.8162;
    SecondaryWeight = (Wtot - 2*PrimaryWeight)/2;
else
    %% Rib Weight Estimation

    StructuralType = 'Machined'; % Machined or Built-up
    Ne = 2; % Number of engines
    Wp = (907+7198)*9.81; % Powerplant weight N
    MTOW = Input.Variables.MTOW;
    Rho = Input.Variables.rho_material; % kg/m3 (Aluminum 2024-T4)
    Kr = 0.5e-3; % Torenbeek
    Tref = 1.0; % Torenbeek
    g = 9.81; % SHOULD RESULTS BE IN N or KG?
    Names = fieldnames(Input.Geometry);
    Saileron = 10;
    Sspoiler = 10;

    Wrib = 0;
    for j = 1:length(Names)
        Chords = getSurfaceChords(Model,Names(j));
        LEPos = getSurfaceLEPos(Model,Names(j));
        MaxTc = getSurfaceMaxTc(Model,Names(j));    
        S = (Chords(1) + Chords(end))/2 ...
            *norm(LEPos(1,2:3)-LEPos(end,2:3));
        Tr = MaxTc(1)*Chords(1);
        Tt = MaxTc(end)*Chords(end);

        Wrib = Wrib + Kr*Rho*S*(Tref+(Tr+Tt)/2)*g; % THIS IS IN N NOW
    end


    %% Leading and Trailing Edge Structures

    Wfle = 0;
    Wfte = 0;
    Wslat = 0;
    Wtef = 0;

    for j = 1:length(Names)    
        if isfield(Input.Geometry.(Names{j}),'HLD')
            if isfield(Input.Geometry.(Names{j}).HLD,'LE')
                Kfle = 1.4;
                PosLE = Input.Geometry.(Names{j}).HLD.LE.Position;
                XHingeLE = Input.Geometry.(Names{j}).HLD.LE.XHinge;
            else 
                Kfle = 1.0;
                PosLE = [0 0];
                XHingeLE = 0;
            end
            if isfield(Input.Geometry.(Names{j}).HLD,'TE')
                PosTE = Input.Geometry.(Names{j}).HLD.TE.Position;
                XHingeTE = Input.Geometry.(Names{j}).HLD.TE.XHinge;
                if strcmp(Input.Geometry.(Names{j}).HLD.TE.Type,'ss')
                    Delta = 0;
                    Ktef = 1.0;    
                elseif strcmp(Input.Geometry.(Names{j}).HLD.TE.Type,'ds')
                    Delta = 45;
                    Ktef = 2.0;
                elseif strcmp(Input.Geometry.(Names{j}).HLD.TE.Type,'ts')
                    Delta = 105;
                    Ktef = 2.4;
                else
                    error('Unknown Trailing edge HLD')
                end               
            else
                Delta = 0;
                Ktef = 0;
                PosTE = [0 0];
                XHingeTE = 0;
            end
        else
            Kfle = 1.0;
            Delta = 0;
            Ktef = 0;
            PosTE = [0 0];
            XHingeTE = 0;
            PosLE = [0 0];
            XHingeLE = 0;
        end

        Chords = getSurfaceChords(Model,Names(j));
        SparPos = getSurfaceSparPos(Model,Names(j));
        LEPos = getSurfaceLEPos(Model,Names(j));

        Sfle = (SparPos(1,1)*Chords(1) + SparPos(end,1)*Chords(end))/2 ...
            *norm(LEPos(1,2:3)-LEPos(end,2:3));
        Sfte = ((1-SparPos(1,end))*Chords(1) + (1-SparPos(end,end))*Chords(end))/2 ...
            *norm(LEPos(1,2:3)-LEPos(end,2:3));
        Sslat = (Chords(1) + Chords(end))/2 ...
            *norm(LEPos(1,2:3)-LEPos(end,2:3))*XHingeLE*(PosLE(2)-PosLE(1));
        Stef = (Chords(1) + Chords(end))/2 ...
            *norm(LEPos(1,2:3)-LEPos(end,2:3))*(1-XHingeTE)*(PosTE(2)-PosTE(1));

        Wfle = Wfle + 75*Sfle*Kfle*(1+sqrt(MTOW/10e6));
        Wfte = Wfte + Sfte*(60*(1+1.6*sqrt(MTOW/10e6))+Delta);

        Wslat = Wslat + 160*Sslat*(1+0.7*sqrt(MTOW/10e6));
        Wtef = Wtef + 100*Stef*Ktef*(1+sqrt(MTOW/10e6));

    end

    %% Control surfaces

    Wspoiler = 110*Sspoiler;

    Waileron = 125*Saileron*(1+0.5*(MTOW/10e6)^(1/4));

    %% Penalties

    WfusConnection = MTOW*0.001;

    WengineConnection = 0.025*(1+0.2*Ne)*Wp;

    Wcutouts = 0;

    if strcmpi(StructuralType,'Machined')
        DeltaNO = 0.5E-3;
    elseif strcmpi(StructuralType,'Built-up')
        DeltaNO = 1E-3;
    else
        error('Unknown Structural Type')
    end

    for j = 1:length(Names)
        Chords = getSurfaceChords(Model,Names(j));
        LEPos = getSurfaceLEPos(Model,Names(j));
        MaxTc = getSurfaceMaxTc(Model,Names(j));    

        S = (Chords(1) + Chords(end))/2 ...
            *norm(LEPos(1,2:3)-LEPos(end,2:3));
        t_cMean = mean([MaxTc(1), MaxTc(end)]);
        Wcutouts = Wcutouts + Rho*g*S*(1+2*t_cMean)*DeltaNO;
    end

    %% Total
    SecondaryWeight = (Wrib + Wfle + Wfte + Wslat + Wtef + Wspoiler + Waileron + WfusConnection + WengineConnection +Wcutouts)/g; % IN KG
end

% disp('Finished Secondary Weight Estimation')
% toc
end
