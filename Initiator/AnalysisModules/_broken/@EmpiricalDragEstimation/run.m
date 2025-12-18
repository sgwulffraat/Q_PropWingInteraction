function run(obj)
%RUN Run Torenbeek's empirical drag estimation method

%% Read Excel data if not yet present
obj.readData;

%% General variables
M = obj.Aircraft.Requirements.CruiseMach;
Alt = obj.Aircraft.Requirements.Altitude;
ATM = Atmosphere(Alt);
V = M*ATM.SpeedOfSound;

Re_C = ATM.Density*V/ATM.DynamicViscosity;      	% Reynolds number per unit length
ReTr = obj.Controller.getSetting('ReTransition');   % Transition Reynolds number

CLmaxResults = obj.Controller.getModuleResults('CleanCLmax');
cl_max = CLmaxResults.CLmax;

% Clean wing maximum lift coefficient range
if isfield(obj.ModuleInput,'CLs') % Given by Drag Module
    CL = obj.ModuleInput.CLs;
else
    CL = linspace(-cl_max/6,cl_max/2,41);
end

% Get latest weight estimation
weightResults = obj.Controller.getModuleResults(obj.Aircraft.WeightMethod);
MTOM = weightResults.HarmonicMission.MTOM;
MissionFM = weightResults.HarmonicMission.FM;

%% Get parts

MainWing = obj.Aircraft.findPart('MainWing');
FuselagePart = obj.Aircraft.findPart('Fuselage');
Engines = obj.Aircraft.findPart('Engine');
HorizontalTail = obj.Aircraft.findPart('HorizontalTail');
Canard = obj.Aircraft.findPart('Canard');
VerticalTail = obj.Aircraft.findPart('VerticalTail');

%% Perform wing drag calculations

if isa(MainWing,'BoxWing')
    MainWingParts = [MainWing.FrontWing; MainWing.RearWing];
else
    MainWingParts = MainWing;
end

CL_MidCruise = sqrt(MTOM*(MTOM-MissionFM))*ATM.Gravity / (0.5 * ATM.Density * V^2 * obj.Aircraft.Reference.Area);

for i = 1:length(MainWingParts)
    
    if ~MainWingParts(i).Mirror
        eqWing = MainWingParts(i).equivalentWing;
        LAMBDA_w = abs(deg2rad(eqWing.Sweep(0.25))); % 25%c sweep
        betafactor = sqrt(1 - M^2);
        LAMBDA_beta = atan(tan(LAMBDA_w) / betafactor); % Corrected sweep
        S_w = eqWing.S; % planform
        A_w = eqWing.AR; % Aspect ratio
        if strcmp(obj.Aircraft.Type,'OvalBlendedWingBody')
            S_w = S_w*2;
            A_w = A_w*2;
        end
        lambda_w = eqWing.Taper; % Taper ratio
        epsilon = deg2rad(eqWing.Twist); % Wing twist (Torenbeek definition: tip orientation wrt root)
        c_mac = eqWing.MAC; % MAC
        toc_w = eqWing.RootTC; % Root T/C
        LAMBDA_w_mid = abs(deg2rad(eqWing.Sweep(0.5))); % 0.5c sweep
        
        if ~isempty(FuselagePart) && ~strcmp(obj.Aircraft.Type,'OvalBlendedWingBody')
            
            LEi = MainWingParts(i).getPosOnLeadingEdge(0);
            TEi = MainWingParts(i).getPosOnTrailingEdge(0);
            LEo = MainWingParts(i).getPosOnLeadingEdge(FuselagePart.Diameter/MainWingParts(i).Span);
            TEo = MainWingParts(i).getPosOnTrailingEdge(FuselagePart.Diameter/MainWingParts(i).Span);
            
            area = 0.5*(abs(cross(LEo-TEi,TEo-LEi)));
            
            S_w_net = S_w - area(3); % net planform
            
        else
            S_w_net = S_w;
        end
        
        % The design lift coefficient for steady horizontal cruise.
        
        
        % Calculate the lift-dependent drag area of a wing due to trailing edge
        % vortices.
        [CDS_Wing_vo(i,:)] = calc_CD_S_w_vo(obj.DataDir,CL,LAMBDA_beta,betafactor,A_w,lambda_w,epsilon,S_w);
        
        % Calculate the three-dimensional profile drag area of the wing.
        [CDS_Wing_p(i,:),Wing_cdp(i,:),Wing_CDp(i,:)] = calc_CD_S_w_p(CL,c_mac,Re_C,ReTr,...
            toc_w,LAMBDA_w_mid,cl_max,CL_MidCruise,S_w_net,S_w);
    end
    
end

% Sum wing components
CDS_Wing_vo = sum(CDS_Wing_vo,1);
CDS_Wing_p = sum(CDS_Wing_p,1);
Wing_cdp = sum(Wing_cdp,1);
Wing_CDp = sum(Wing_CDp,1);

S_w = obj.Aircraft.Reference.Area;

%% Perform fuselage calculations

if ~isempty(FuselagePart)
    
    % Lift coefficients
    alpha_cr = obj.Controller.getSetting('AoACruise');
    cl_alpha = 6.1;
    k_datcom = betafactor*cl_alpha/(2*pi);
    CL_alpha = ((2 * pi) / ((2 / (betafactor * A_w)) + ...
        sqrt(1 / (k_datcom ^2 * cos(LAMBDA_beta) ^2) + ...
        (2 / (betafactor * A_w)) ^2)) / betafactor);
    CL0 = CL_MidCruise / CL_alpha*alpha_cr;
    
    % equivalent diameter
    d_f_hor = FuselagePart.Diameter;
    d_f_ver = FuselagePart.Height;
    A_fC = pi * d_f_hor / 2 * d_f_ver / 2;
    d_f_eff = sqrt((4 / pi) * A_fC);
    
    % lengths
    l_fN = FuselagePart.NoseShapeFactor * FuselagePart.Length; % Nose length
    l_fA = FuselagePart.TailShapeFactor * FuselagePart.Length; % Tail length
    l_fC = FuselagePart.Length - l_fN - l_fA; % Center length
    l_f = FuselagePart.Length;
    
    % Upsweep angle
    CamberLine = sum(FuselagePart.CenterAirfoil(:,2:3),2)/2;
    index = find(diff(CamberLine)==0,1,'last');
    upsweep = mean(FuselagePart.CenterAirfoil(end,2:3))-CamberLine(index);
    beta_f = atan(upsweep/l_fA);
    
    % Areas
    Aside = FuselagePart.planform(2);
    Awet = FuselagePart.surfaceArea;
    volume = FuselagePart.Volume;
    
    % Calculate the vortex drag area induced by fuselage lift.
    [CDS_Fuse_vo] = calc_CD_S_fu_vo(volume, CL, CL0, CL_alpha);
    
    % Calculate the profile drag area of the aircraft fuselage.
    [CDS_Fuse_p,DELTA_ab_CDS] = calc_CD_S_fu_p(CL,Re_C,ReTr, ...
        d_f_eff, l_f, l_fC, l_fN, l_fA, Aside, Awet,...
        CL0, CL_alpha, beta_f);
else
    CDS_Fuse_vo = 0;
    CDS_Fuse_p = 0;
    DELTA_ab_CDS = 0;
end

%% Engines

if ~isempty(Engines)
    
    Ne_prop = 0;
    Ne_jet = 0;
    Ne_fan = 0;
    Ne_TR = 0;
    BPRs = [];
    for i = 1:length(Engines)
        if strcmp(Engines{1,i}.Type,'TurboFan')
            if Engines{1,i}.BypassRatio < 1 % some margin, BPR=0 is pure jet
                Ne_jet = Ne_jet + 1;
            else
                Ne_fan = Ne_fan + 1;
            end
            if Engines{1,i}.ThrustReverser;
                Ne_TR = Ne_TR + 1;
            end
            BPRs = [BPRs, Engines{1,i}.BypassRatio];
        elseif strcmp(Engines{1,i}.Type,'TurboProp')
            Ne_prop = Ne_prop + 1;
        end
    end
    BPR = mean(BPRs);
    
    AllParts = obj.Aircraft.findPart('AllParts');
    % expand boxwing in its components
    for i = 1:length(AllParts)
        if isa(AllParts{i},'BoxWing')
            [~,~,~,Parts] = AllParts{i}.getGeometry;
            AllParts = [AllParts Parts];
        end
    end
    
    AllNames = cellfun(@(P) removeSpaces(P.Name), AllParts,'UniformOutput',false);
    % Find the location of engine 1
    location = removeSpaces(Engines{1,1}.Location);
    % Correction factor for nacelle interference drag --> note: 3 jet
    % aircraft are not considered
    if isa(AllParts{ismember(AllNames,location)},'Wing')
        e_mount = 1;
    else
        e_mount = 2;
    end
    
    % Pylon dimensions
    % Length, Height, Thickness
    l_py = 0.8*Engines{1,1}.Length; %Rough Estimate
    if e_mount == 1
        if MainWing.Mirror
            span = MainWing.Span;
        else
            span = MainWing.Span/2;
        end
        
        engineLEpos = MainWing.getPosOnLeadingEdge(abs(Engines{1,1}.Position(2)-MainWing.Position(2))/span);
        
        h_py = abs(engineLEpos(3) - Engines{1,1}.Position(3)) - Engines{1,1}.Diameter/2;
        LAMBDA_py = atan2(abs(engineLEpos(1) - Engines{1,1}.Position(1)),h_py);
    else
        if ~isempty(FuselagePart)
            h_py = abs(Engines{1,1}.Position(2) - FuselagePart.Position(2)) - ...
                Engines{1,1}.Diameter/2 - FuselagePart.Diameter/2;
        else
            h_py = 0.25*Engines{1,1}.Diameter; %Rough Estimate
        end
        LAMBDA_py = deg2rad(7);
    end
    t_py = 0.2*Engines{1,1}.Diameter; %Rough Estimate
    
    l_n_plug = 0;
    d_n_plug = 0;
    l_n_gg = 0;
    d_n_gg = 0;
    V_gg = 450;
    T_gg = 550;
    
    
    if Ne_prop ~= 0
        l_n_eff_prop = Engines{1,1}.Length;
        d_n_eff_prop = Engines{1,1}.Diameter;
        l_n_fan = 0;
        d_n_fan = 0;
        Psh = 0;
        obj.showMessage('Turboprop not completely implemented!');
    else
        l_n_eff_prop = 0;
        d_n_eff_prop = 0;
        l_n_fan = Engines{1,1}.Length;
        d_n_fan = Engines{1,1}.Diameter;
        Psh = 0;
    end
    
    MainPart = obj.Aircraft.findPart('MainPart');
    if isa(MainPart,'Wing')
        height = MainPart.TcRatios(1)*MainPart.RootChord;
    else
        height = MainPart.Height;
    end
    distance = (MainWing(1).Position(3) - MainPart.Position(3)) / height;
    
    w_high = 0;
    w_low = 0;
    if distance < -0.15
        w_low = 1;
    elseif distance >= 0.15
        w_high = 1;
    end
    
    x_cr = 0; % boundary layer transition distance
    
    % Calculates total drag area of the engines.
    [CDS_Engine_p,CDS_Nacelle] = calc_CD_S_e_p(Ne_prop, Ne_jet, Ne_fan, l_n_eff_prop, ...
        d_n_eff_prop, l_py, h_py, t_py, LAMBDA_py, l_n_plug, d_n_plug, ...
        x_cr, l_n_fan, d_n_fan, Re_C, l_n_gg, d_n_gg, M, V_gg, T_gg);
    
    % Calculate the change in drag due to interferance between the nacelles and
    % the airframe.
    [DELTA_int_Nacelle_CDS] = calc_DELTA_i_na_CD_S(Ne_prop, Ne_jet, Ne_fan, ...
        d_n_eff_prop, w_low, w_high, e_mount, BPR, CDS_Engine_p);
    
end

%% Control Surfaces
% Determine the cg --> most front cg harmonic mission is assumed
x_cg = weightResults.MissionCG.Harmonic(1,1);

Cm_ac = -0.04; % VERIFY
[c_mac,x_lemac] = MainWing(1).meanAeroChord;
x_ac = x_lemac(1) + 0.25*c_mac;

if ~isempty(HorizontalTail)
    for i = 1:length(HorizontalTail)
        
        eqWing = HorizontalTail(i).equivalentWing;
        S_ht = eqWing.S;
        l_ht = (HorizontalTail(i).Position(1) + HorizontalTail(i).RootChord*0.25) ...
            - (MainWing.Position(1) + MainWing.RootChord*0.25);
        A_ht = eqWing.AR;
        
        c_ht = 0.5*(eqWing.RootChord + eqWing.TipChord);
        LAMBDA_ht = deg2rad(eqWing.Sweep(0.25));
        toc_ht = eqWing.RootTC;
        
        % Calculate the drag area resulting from the lift on the horizontal
        % tailplane.
        [CDS_HT_vo(i,:),CL_HT(i,:)] = calc_CD_S_ht_vo(CL, Cm_ac, x_cg, x_ac, c_mac, S_ht,...
            l_ht, A_ht, S_w);
        
        % Calculate the profile drag area of the horizontal tailplane.
        [CDS_HT_p(i,:)] = calc_CD_S_ht_p(c_ht, Re_C, ReTr, LAMBDA_ht, Cm_ac, ...
            CL, x_cg, x_ac, c_mac, S_ht, l_ht, S_w, A_ht, toc_ht);
    end
    CDS_HT_vo = sum(CDS_HT_vo,1);
    CL_HT = sum(CL_HT,1);
    CDS_HT_p = sum(CDS_HT_p,1);
else
    CDS_HT_vo = 0;
    CL_HT = 0;
    CDS_HT_p = 0;
end

if ~isempty(Canard)
    for i = 1:length(Canard)
        eqCN = Canard(i).equivalentWing;
        S_cn = eqCN.S;
        l_cn = (Canard(i).Position(1) + Canard(i).RootChord*0.25) ...
            - (MainWing.Position(1) + MainWing.RootChord*0.25);
        A_cn = eqCN.AR;
        
        c_cn = 0.5*(eqWing.RootChord + eqWing.TipChord);
        LAMBDA_cn = deg2rad(eqWing.Sweep(0.25));
        toc_cn = eqWing.RootTC;
        
        % Calculate the drag area resulting from the lift on the canard
        [CDS_Canard_vo(i,:),CL_Canard(i,:)] = calc_CD_S_ht_vo(CL, Cm_ac, x_cg, x_ac, c_mac, S_cn,...
            l_cn, A_cn, S_w);
        
        % Calculate the profile drag area of the horizontal tailplane.
        [CDS_Canard_p(i,:)] = calc_CD_S_ht_p(c_cn, Re_C, ReTr, LAMBDA_cn, Cm_ac, ...
            CL, x_cg, x_ac, c_mac, S_cn, l_cn, S_w, A_cn, toc_cn);
    end
    CDS_Canard_vo = sum(CDS_Canard_vo,1);
    CL_Canard = sum(CL_Canard,1);
    CDS_Canard_p = sum(CDS_Canard_p,1);
else
    CDS_Canard_vo = 0;
    CL_Canard = 0;
    CDS_Canard_p = 0;
end

if ~isempty(VerticalTail)
    for i = 1:length(VerticalTail)
        eqVT = VerticalTail(i).equivalentWing;
        S_vt = eqVT.S;
        c_vt = 0.5*(eqVT.RootChord + eqVT.TipChord);
        LAMBDA_vt = deg2rad(eqVT.Sweep(0.25));
        toc_vt = eqVT.RootTC;
        
        % Calculate the profile drag area of the vertical tailplane.
        [CDS_VT_p(i,:)] = calc_CD_S_vt_p(S_vt, Re_C, ReTr, c_vt, LAMBDA_vt, ...
            toc_vt);
    end
    CDS_VT_p = sum(CDS_VT_p,1);
else
    CDS_VT_p = 0;
end

%% Wing-Fuselage interference

if ~isempty(MainWing) && ~isempty(FuselagePart)
    
    b_w = sum(arrayfun(@(W) W.Span, MainWing));
    x_w = MainWing(1).Position(1);
    if isa(MainWing,'BoxWing')
        c_w_root = MainWing.RearWing.RootChord;
        t_w_root = MainWing.FrontWing.TcRatios(1)*c_w_root;
    else
        c_w_root = MainWing(1).RootChord;
        t_w_root = MainWing(1).TcRatios(1)*c_w_root;
    end
    
    % Calculate change in vortex drag area due to fuselage - wing interference.
    [DELTA_i_WF_CDS_vo] = calc_DELTA_i_wf_CD_S_vo(d_f_eff, b_w, S_w, ...
        lambda_w, CL0, A_w);
    
    % Calculate change in profile drag area due to viscous interference between
    % the wing and the fuselage.
    [DELTA_int_WF_CDS_p] = calc_DELTA_i_wf_CD_S_p(A_w,beta_f, CDS_Fuse_p, ...
        CDS_Fuse_vo, CL0, CL_alpha, DELTA_ab_CDS, c_mac, CL, d_f_hor, x_w, ...
        c_w_root, Re_C, ReTr, w_low, w_high, t_w_root, LAMBDA_w);
    
else
    DELTA_i_WF_CDS_vo = 0;
    DELTA_int_WF_CDS_p = 0;
end

%% Effect of wing wake on HT

if ~isempty(MainWing) && ~isempty(HorizontalTail) && length(MainWing) == 1
    for i = 1:length(HorizontalTail)
        h_ht = HorizontalTail(i).Position(3) - MainWing.Position(3);
        
        % Calculate the change in lift induced vortex drag resulting from the fact
        % that the tailplane lies in the downwash of the main wing, and thus the
        % lift vector of the tailplane is tilted backwards
        [DELTA_int_WHT_CDS_vo(i,:)] = calc_DELTA_i_tp_CD_S_vo(CL, CL_HT, S_ht, l_ht, ...
            b_w, h_ht, CL_alpha, A_w, lambda_w);
    end
    DELTA_int_WHT_CDS_vo = sum(DELTA_int_WHT_CDS_vo,1);
else
    DELTA_int_WHT_CDS_vo = 0;
end

% Current non-induced drag components
CD_S =  CDS_Wing_p + CDS_Fuse_p + CDS_HT_p + CDS_VT_p + CDS_Engine_p;
% The zero lift drag coefficient.
[~,id0] = min(abs(CL));
CD0_S = CD_S(id0);

% Calculate changes in drag coefficient due to protuberances, surface
% imperfections and other extras.
[DELTA_PSE_CDS] = calc_DELTA_pse_CD_S(Psh, Ne_prop,d_n_fan, Ne_jet, Ne_TR, ...
    CDS_Nacelle, CDS_Engine_p, CDS_Fuse_p, CDS_Wing_p, CD0_S);

%% Profile drag due to deflection of elevators for pitch trim.
CruiseTrimPitchCA = obj.Controller.getSetting('CATrim_CruiseTrimPitchCA');
% AeroResults = obj.Controller.getModuleResults('AVLAero');
AVLVLMResults = obj.Controller.getModuleResults('AVLVLM');

Fuselages = obj.Aircraft.findPart('Fuselage'); % ---------------------- are also found above with findPart
MainWings = obj.Aircraft.findPart('MainWing');
HorizontalTail = obj.Aircraft.findPart('HorizontalTail');
Canard = obj.Aircraft.findPart('Canard');
% Make cell if its no cell -required in order to group into AllParts
if ~iscell(Fuselages)
    Fuselages = {Fuselages};
end
if ~iscell(MainWings)
    MainWings = {MainWings};
end
if ~iscell(HorizontalTail)
    HorizontalTail = {HorizontalTail};
end
if ~iscell(Canard)
    Canard = {Canard};
end
AllParts = [MainWings HorizontalTail Canard Fuselages];

aftsection = obj.Controller.getSetting('CATrim_aftsection'); % what part of the rear section should be looked at for calculating camber

%deleted Cruise CA trim (CruiseTrimPitchCA), since control allocation not working
totalCDP = 0;
for parts_i = 1:length(AllParts)
    currentPart = AllParts{parts_i};
    if length(currentPart) == 2 % if 2 wings are present, then only one of them should be looked at!
        currentPart = currentPart(1);
    end
    if ~isempty(currentPart)
        switch class(currentPart)
            case 'Wing'
                SectionPositions = currentPart.SectionPositions;
                Sweeps = currentPart.Sweeps(0.25);
                Tapers = currentPart.Tapers;
                Sections = currentPart.Sections;
                Controls = currentPart.Controls;
                
                locationCS = regexp(Controls,'elevator*','match');
                for i=1:length(locationCS)
                    if ~isempty(locationCS{i})
                        cf_c = 1-currentPart.ControlHinge{i};
                        elevName = char(locationCS{i});
                        if cf_c <= 0.4 % see if a flap is located, or all moving surface is present.
                            % If all moving, then no profile drag increment is calculated
                            deflectionElev = AVLVLMResults.Cruise.Trim.(strcat(elevName)); 
                            % deflectionElev = AeroResults.(strcat(elevName));
                            SectionPosition = SectionPositions(i:i+1);
                            camber = getCamberAirfoil(obj, aftsection, Sections(i)); % is given in [deg]
                            % calculate the additional profileDragIncrement, due to the
                            % deflection of this Elevator
                            totalCDP = totalCDP + ESDU87024_dragincrement(SectionPosition,Tapers(i),deflectionElev,camber,cf_c,Sweeps(i));
                        elseif cf_c > 0.4
                            obj.Results.DELTA_CDPCruiseTrim.(strcat(elevName)) = 0; % if all moving surface, then this is already calculated above
                        end
                    end
                end
            case 'BoxWing'
                BoxWing = currentPart;
                for wings = 1:2 % take Front wing (=1) and rear wing (=2)
                    if wings == 1
                        currentPart = BoxWing.FrontWing;
                    elseif wings ==2
                        currentPart = BoxWing.RearWing;
                    end
                    SectionPositions = currentPart.SectionPositions;
                    Sweeps = currentPart.Sweeps(0.25);
                    Tapers = currentPart.Tapers;
                    Sections = currentPart.Sections;
                    Controls = currentPart.Controls;
                    
                    locationCS = regexp(Controls,'elevator*','match');
                    for i=1:length(locationCS)
                        if ~isempty(locationCS{i})
                            cf_c = 1-currentPart.ControlHinge{i};
                            elevName = char(locationCS{i});
                            if cf_c <= 0.4 % see if a flap is located, or all moving surface is present.
                                %                                     If all moving, then no profile drag increment is calculated
                                deflectionElev = AVLVLMResults.Cruise.Trim.(strcat(elevName)); 
								% deflectionElev = AeroResults.(strcat(elevName));
                                SectionPosition = SectionPositions(i:i+1);
                                camber = getCamberAirfoil(obj, aftsection, Sections(i));
                                % calculate the additional profileDragIncrement, due to the
                                % deflection of this Elevator
                                totalCDP = totalCDP + ESDU87024_dragincrement(SectionPosition,Tapers(i),deflectionElev,camber,cf_c,Sweeps(i));
                            elseif cf_c > 0.4
                                obj.Results.DELTA_CDPCruiseTrim.(strcat(elevName)) = 0;
                            end
                        end
                    end
                end
            case 'Fuselage'
                % assuming that the full fuselage rear has an elevator, the following is set up
                Sweeps = 0;
                Tapers = 0;
                halfSpan = MainWing(1).Span; % Take the width of
                % the first MainWing. The span of ovalBWB wing is
                % defined as with of only 1 wing, while span of all
                % other configs is defined as total span, from tip to
                % tip (including fuselage)
                halfWidthFus = currentPart.Diameter/2;
                fus2Wingratio = halfWidthFus/(halfSpan+halfWidthFus);
                SectionPosition = [0 fus2Wingratio];
                Controls = currentPart.Controls;
                if ~isempty(Controls)
                    locationCS = regexp(Controls,'elevator*','match');
                    for i=1:length(locationCS)
                        if ~isempty(locationCS{i})
                            elevName = char(locationCS{i});
							deflectionElev = AVLVLMResults.Cruise.Trim.(strcat(elevName)); 
                            % deflectionElev = AeroResults.(strcat(elevName));
                            cf_c = 1-currentPart.ControlHinge{i}; % chord fraction of current CS
                            camber = -rad2deg(beta_f); % above, the boattail-angle is calculated, which, if taken negatively is representing the camber of the fuselage
                            % not sure if beta_f is ever negative,
                            % thereby making the camber ever
                            % positive, at all...
                            % calculate the additional profileDragIncrement, due to the
                            % deflection of this Elevator
                            if cf_c <= 0.4
                                totalCDP = totalCDP + ESDU87024_dragincrement(SectionPosition,Tapers,deflectionElev,camber,cf_c,Sweeps);
                            elseif cf_c > 0.4
                                obj.Results.DELTA_CDPCruiseTrim.(strcat(elevName)) = 0;
                            end
                        end
                    end
                end
        end
    end
end
obj.Results.DELTA_CDPCruiseTrim.(strcat('Total')) = totalCDP;
minCDP = totalCDP;

%% Post-processing

% Store individual contributions
Parts = [];
Parts.MainWing.CDp = CDS_Wing_p/S_w;
Parts.MainWing.CDi = CDS_Wing_vo/S_w;
Parts.Fuselage.CDp = CDS_Fuse_p/S_w;
Parts.Fuselage.CDi = CDS_Fuse_vo/S_w;
Parts.Engines.CDp = CDS_Engine_p/S_w;
Parts.HorizontalStabiliser.CDp = CDS_HT_p/S_w;
Parts.HorizontalStabiliser.CDi = (CDS_HT_vo + DELTA_int_WHT_CDS_vo)/S_w;
Parts.VerticalStabiliser.CDp = CDS_VT_p/S_w;
Parts.VerticalStabiliser.CDi = 0;
Parts.Canard.CDp = CDS_Canard_p/S_w;
Parts.Canard.CDi = CDS_Canard_vo/S_w;
Parts.Interference = (DELTA_int_WF_CDS_p + DELTA_int_Nacelle_CDS)/S_w;
Parts.PSE = DELTA_PSE_CDS/S_w;

obj.Results.Components = Parts;

% Store separate types of drag
CDp.Mainwing = CDS_Wing_p/S_w;
CDi.MainWing = CDS_Wing_vo/S_w;
CDp.Fuselage = CDS_Fuse_p/S_w;
CDi.Fuselage = CDS_Fuse_vo/S_w;
CDp.Engines = CDS_Engine_p/S_w;
CDp.HorizontalStabiliser = CDS_HT_p/S_w;
CDi.HorizontalStabiliser = (CDS_HT_vo + DELTA_int_WHT_CDS_vo)/S_w;
CDp.VerticalStabiliser = CDS_VT_p/S_w;
CDi.VerticalStabiliser = 0;
CDp.Canard = CDS_Canard_p/S_w;
CDi.Canard = CDS_Canard_vo/S_w;

Contributions.CDp = CDp;
Contributions.CDi = CDi;
Contributions.Interference = (DELTA_int_WF_CDS_p + DELTA_int_Nacelle_CDS)/S_w;
Contributions.PSE = DELTA_PSE_CDS/S_w;

% Sum the drag area components of the clean configuration and divide by the
% reference area -which is the main wing area- to get the drag coefficient.
CDp_sum = (CDS_Wing_p+ CDS_Fuse_p + CDS_Engine_p + CDS_HT_p + CDS_VT_p + ...
    DELTA_int_WF_CDS_p + DELTA_int_Nacelle_CDS + DELTA_PSE_CDS + ...
    CDS_Canard_p) / S_w;

CDvo_sum = (CDS_Wing_vo + CDS_Fuse_vo + CDS_HT_vo + DELTA_i_WF_CDS_vo + ...
    + DELTA_int_WHT_CDS_vo + CDS_Canard_vo) / S_w;

Contributions.CDi_sum = CDvo_sum;
Contributions.CDp_sum = CDp_sum;

obj.Results.Contributions = Contributions;

CD = CDp_sum + CDvo_sum;

obj.Results.CL = CL;
obj.Results.CD = CD;
[obj.Results.CDmin,idCD] = min(CD);
obj.Results.CLmin = CL(idCD);
obj.Results.CD0 = interp1(CL,CD,0,'linear','extrap');
[obj.Results.LDmax,idLD] = max(CL./CD);
obj.Results.CL_LDmax = CL(idLD);
obj.Results.CD_LDmax = CD(idLD);

% Fit a second order polynomial to CD vs CL
% The combined data poorly fits CD, so this is turned off!

% Fit.CD  = polyfit(CL, CD , 2);
% Fit.CDp = polyfit(CL, CDp_sum, 2);
% Fit.CDv = polyfit(CL, CDvo_sum, 2);
% obj.Results.Fits = Fit;

% obj.Results.CruiseCL = CL_MidCruise;
% obj.Results.CruiseCD = polyval(Fit.CD, CL_MidCruise);
% % add the profile drag increase due to deflection of CSes to the profile drag for further calculation, taken from lowest drag of all CAmethods
% obj.Results.CruiseCDp = polyval(Fit.CDp, CL_MidCruise) + minCDP;
% obj.Results.CruiseCDv = polyval(Fit.CDv, CL_MidCruise);

%% Plot resulting drag polar

obj.Controller.getFigure(22);
clf

subplot(1,2,1)
hold on
plot(CD,CL,'linewidth',1.5)
plot(CDp_sum,CL,CDvo_sum,CL)
plot(CD(idLD),CL(idLD),'go','linewidth',2)
grid on
legend('C_D','C_D profile','C_D induced','L/D max','location','best');
xlabel('Drag coefficient [-]')
ylabel('Lift coefficient [-]')
title('Empirical Drag Estimation')
plot(get(gca,'XLim'),[0 0],'k')
plot([0,CD(idLD)*1.5],[0,CL(idLD)*1.5],'g--')
hold off

subplot(1,2,2)
hold on
plot(CDp.Mainwing,CL)
plot(CDp.Mainwing+CDp.Fuselage,CL)
plot(CDp.Mainwing+CDp.Fuselage+CDp.HorizontalStabiliser+CDp.Canard,CL)
plot(CDp.Mainwing+CDp.Fuselage+CDp.HorizontalStabiliser+CDp.Canard+CDp.VerticalStabiliser,CL)
plot(CDp.Mainwing+CDp.Fuselage+CDp.HorizontalStabiliser+CDp.Canard+CDp.VerticalStabiliser+CDp.Engines,CL)
plot(CDp_sum-Contributions.PSE,CL)
plot(CDp_sum,CL)
grid on
title('Sum of all non-lift induced drag components')
legend('MainWing','+ Fuselage','+ H-tail/Canard','+ Vtail','+ Nacelles','+ Interference','+ PSE (total)','location','best')
xlabel('Drag coefficient [-]')
ylabel('Lift coefficient [-]')
plot(get(gca,'XLim'),[0 0],'k')
hold off

run@AnalysisModule(obj);

end
