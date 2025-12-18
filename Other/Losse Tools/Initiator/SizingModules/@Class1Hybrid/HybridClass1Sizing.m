function HybridClass1Sizing(obj)

%%% Description
%
% This script combines the wing-loading power-loading diagrams and mission
% analysis to carry out the complete "Class-1.5" sizing of an HEP aircraft
% including aero-propulsive interaction effects. A description of the
% method can be found in the paper by de Vries, Brown and Vos (2018). The
% way in which aero-propulsive interaction effects are accounted for is
% briefly described in "WP_WS_diagram.m". The aero-propulsive models are
% specified in "WingPropDeltas.m". The powertrain model is described in
% "PowerTransmissionComputation_v2". The input parameters of the code are 
% described and specified in "Input.m". 
%
% The user is strongly recommended to monitor the messages displayed in the
% command window, since important warnings may be shown and input data may
% be modified for consistency. For a "properly" sized aircraft, with the
% correct input settings, no warnings should appear. Only ignore these
% messages if you understand them and are sure they do not lead to 
% erroneous results. 
% 
% After running, the following variables (structures) should appear in the 
% workspace:
%
%   - a: contains aerodynamic properties such as the assumed CLmax or CD0
%       in the different flight conditions evaluated in the WS-WP diagram,
%       as well as wing geometries such as AR or TR. Defined by user in
%       "Input.m"
%   - AC: indicates which constraint is active/limiting for each powertrain
%       component's power loading, as well as wing loading, depending on
%       the design criteria chosen. For example, "AC.minGT.bat" gives the
%       name of the constraint which limits the minimum battery size when
%       selecting the design wing-loading corresponding to minimum gas
%       turbine size. AC is computed in "ComputeDesignPoint.m".
%   - AEROdes: provides the aerodynamic (such as CL, L/D,...) and
%       operational (such as v, M,...) properties of the aircraft in a
%       determined flight condition (= constraint) for a given design
%       point. For example, "AEROdes.minWS.cr.v" returns the velocity
%       required during the cruise constraint at the design wing loading
%       corresponding to minimum wing area (maximum W/S). AEROdes is
%       obtained in "ComputeDesignPoint.m".
%   - aircraft: structure summarizing basic top-level results. The
%       degree-of-hybridization included in "aircraft" is the total
%       installed DOH, so the available battery energy is considered, and
%       not the one used during the actual mission (e.g. if the battery is
%       sized by power constraint, part of the energy is never used).
%   - c: constants specified by the user in "Input.m", such as gravity or
%       sea-level atmospheric density.
%   - f: contains anonymous functions such as the power lapse of the
%       engine, atmospheric density lapse, or the weight of a powertrain
%       component as a function of installed power. Specified by user in
%       "Input.m".
%   - m: specifies operational/mission parameters, divided into flight
%       conditions (= constraints). For exmaple, "m.TO.h" is the altitude
%       at which take-off is performed. Some variables are specified by the
%       user in "Input.m"; others are computed along the way and added to
%       the structure.
%   - M: mass breakdown of the aircraft, as obtained from the mission
%       analysis. It is obtained from the "ComputeWeights.m" function. It
%       contains the following fields (all in [kg]):
%           - f: total fuel mass on board
%           - f_miss: fuel mass used during nominal mission (taxi + TO +
%               climb + cruise + descent + landing + taxi; no loiter or
%               diversion)
%           - bat: total battery mass on board. It is equal to the most
%               limiting case between bat_E and bat_P
%           - bat_miss: battery mass required to provide the energy
%               consumed during the nominal mission (taxi + TO + climb + 
%               cruise + descent + landing + taxi; no loiter or diversion,
%               no SOC margin.
%           - bat_E: battery mass that would be required to satisfy energy
%               requirements, including a SOC margin.
%           - bat_P: battery mass that would be required to satisfy the
%               power requirements
%           - EM1: mass of all primary electrical machines (combined) 
%           - EM2: mass of all secondary electrical machines (combined) 
%           - GT: mass of all gas turbines (combined) 
%           - w: wing mass
%           - OEM: operative empty mass EXCLUDING wing and powertrain (so
%               also no battery mass)
%           - TOM: total take-off mass
%           - PL: payload mass
%   - MA: collects results of the mission analysis ("MissionAnalysis.m",
%       unsuprisingly). One field exists per mission segment. For each
%       mission segment, several parameters are specified as an array, with
%       each element of the array corresponding to a timestep along the
%       mission segment. For example, "MA.Dcl.Ef" refers to the fuel energy
%       remaining on the aircraft (as a function of time) during the climb
%       phase of the diversion mission. MA also collects the resulting fuel
%       fractions and degree-of-hybridization of the aircraft.
%   - MA_in: input parameters for the mission analysis specified by the
%       user in "Input.m", such as Range, diversion altitude, and initial
%       guesses for OEM or DOH. Additional parameters are added per mission
%       segment throughout "MissionAnalysis.m".
%   - p: powertrain parameters specified by user in "Input.m", including
%       several which are flight-condition dependent. For example,
%       "p.L.etap1" refers to the propulsive efficiency of the primary
%       propulsors in landing conditions.
%   - s: program settings, such as convergence tolerances, figure numbers,
%       etc. Specified by user in "Input.m". The handles of the figures
%       generated are added to "s.figs".
%   - TW: Thrust-to-weight ratio of the different constraints evaluated in
%       the WP-WS diagram. Created in the different constraint functions
%       called in "WP_WS_diagram.m". The wing loading values at which the
%       TW arrays are specified are given by the structure "WS".
%   - TW_WSdes: Thrust-to-weight ratio evaluated at the different design
%       wing-loadings (specified in "WSdes") for each constraint. For
%       example, "TW_WSdes.minp.cr" refers to the thrust-to-weight ratio
%       obtained during cruise when selecting the wing loading
%       corresponding to minimum propulsive power as design point. TW_WSdes
%       is computed in "ComputeDesignPoint.m".
%   - WP_comp: contains the sizing power-loading values of each component 
%       of the powertrain, for each constraint and as a function of "WS".
%       For example, "WP_comp.cr.GB" gives, as a function of wing loading,
%       the sizing power-loading value (i.e. the maximum value the
%       component has to be able to produce/absorb) of the gearbox in
%       cruise conditions. This structure is generated as output of the
%       constraint functions in "WP_WS_diagram.m".
%   - WP_loss: contains the power-loading losses of each component 
%       of the powertrain, for each constraint and as a function of "WS".
%       For example, "WP_loss.cr.GB" gives, as a function of wing loading,
%       the amount of power lost due to e.g. heat dissipation (expressed
%       as a power-lodaing) in the gearbox in cruise conditions. This 
%       structure is generated as output of the constraint functions in 
%       "WP_WS_diagram.m".
%   - WP_path: contains the power-loading values of the different paths
%       that link the different components of the powertrain, for each 
%       constraint and as a function of "WS". For example, "WP_path.cr.s1" 
%       gives, as a function of wing loading, the power transmitted through
%       the primary shaft, from the gearbox to the primary propulsor 
%       (expressed as a power-loading). This structure is generated as 
%       output of the constraint functions in "WP_WS_diagram.m".
%   - WP_select: a series of WP-arrays obtained from WP_comp, WP_loss, or 
%       WP_path, which are manually selected at the end of 
%       "WP_WS_diagram.m" and passed on to "ComputeDesignPoint.m" in order
%       to evaluate the design points which lead to maximum power-loading
%       values of the fields specified (per constraint) in WP_select.
%   - WPdes: design power-loadings obtained from "ComputeDesignPoint.m" for
%       different design criteria. For example, "WPdes.minWS.GTM" refers to
%       the required power loading of the gas turbine (corrected to
%       TO/SL/max thrust conditions) when selecting the design point
%       corresponding to minimum wing area. The results in this structure
%       determine the installed power of the different powertrain 
%       components during the mission analysis, once the aircraft weight is 
%       known.
%   - WS: contains the wing-loading values at which TW and WP are sampled
%       for each constraint in the WP-WS diagram. These arrays are
%       generated in the constraint functions in "WP_WS_diagram.m".
%   - WSdes: wing-loading values of the design points selected. For
%       example, "WSdes.minbat" gives the wing loading value at which the
%       required battery power is minimized. Obtained from
%       "ComputeDesignPoint.m".
%
%%% Reynard de Vries
%%% TU Delft
%%% Date created: 04-04-18
%%% Last modified: 01-11-19

[a,p,m,const,s,f,MA_in] = obj.InputHybrid();

% Check input is consistent
if s.printMessages == 1
    disp([s.levelString '> Checking input settings'])
end
[a,p,m,s,f,MA_in] = CheckInputHybrid(a,p,m,s,f,MA_in);

% Generate wing-loading power-loading diagrams
if s.printMessages == 1
    disp([s.levelString '> Evaluating W/S-W/P diagram'])
end
[WS,WP_select,TW,WSdes,WPdes,TW_WSdes,AEROdes,D2Wdes,D2Wdes_conv,AC,a,m,p,s] = WP_WS_diagram(a,m,p,f,s,const);

% Run mission analysis
if s.printMessages == 1
    disp([s.levelString '> Class 1 OEM/MTOM estimate'])
end
[class1WeightResults] = obj.estimateClass1Weight();

%% TODO for all missions!
% Run mission analysis
if s.printMessages == 1
    disp([s.levelString '> Starting Mission Analysis'])
end
[s,WPdes] = obj.estimateClass1Missions(a,p,m,const,s,f,MA_in,class1WeightResults,WPdes,WSdes,AEROdes);

%retrieve sizing missions for plotting
MA =  obj.Results.HarmonicMission.hybridData.MA;
M  =  obj.Results.HarmonicMission.hybridData.M;

%% Generate additional plots if desired

% I. Powertrain plots
% (Note: the power paths used here come from the
% constraints, not the mission analysis! So the powers shown do not
% necessarily coincide with a given point on the MA mission profile)
if s.plotPowertrain == 1
    if s.printMessages == 1
        disp([s.levelString '> Generating powertrain plots'])
    end
    P_path.cr = structfun(@(x) 1./x/m.cr.f*M.TOM*const.g/1e6,...
        WP_path.cr,'UniformOutput',0);
    P_path.TO = structfun(@(x) 1./x/m.TO.f*M.TOM*const.g/1e6,...
        WP_path.TO,'UniformOutput',0);
    P_path.L = structfun(@(x) 1./x/m.L.f*M.TOM*const.g/1e6,...
        WP_path.L,'UniformOutput',0);
    [s.figs(end+1)] = PlotPowertrain(P_path.cr,WS.cr,...
        WSdes.(s.SelDes),s.figStart+size(s.figs,2),'%6.2f',...
        'Cruise constraint [MW]');
    [s.figs(end+1)] = PlotPowertrain(P_path.TO,WS.TO,...
        WSdes.(s.SelDes),s.figStart+size(s.figs,2),'%6.2f',...
        'Take-off constraint [MW]');
    [s.figs(end+1)] = PlotPowertrain(P_path.L,NaN,...
        NaN,s.figStart+size(s.figs,2),'%6.2f',...
        'Landing constraint [MW]');
    clear('P_path')
end

% II. Aerodynamic polar in cruise conditions
if s.Polar.plot == 1
    if s.printMessages == 1
        disp([s.levelString '> Generating cruise polar'])
    end
    [~,~,~,~,s.figs(end+1)] = CreateLiftDragPolarMap(WSdes.(s.SelDes),...
        'cr',a,p,f,s,const,m,1);
end

% III. Power-control envelopes
if s.Env.plot == 1
    if s.printMessages == 1
        disp([s.levelString '> Generating power-control envelope(s)'])
    end
    [s] = CreatePowerControlEnvelope(p,s,f,const,WPdes,AEROdes,MA,M);
end

% IV. Add drag requirements to stall constraint
if s.LandingCheck.plot == 1
    if s.printMessages == 1
        disp([s.levelString '> Adding landing drag requirements'])
    end
    [s,AEROdes] = CreateLandingDragRequirements_v2(a,m,p,f,s,const,WSdes,WPdes,AEROdes);
end

%% End

% Write results to Initiator structure
obj.Results.WS = WSdes.minWS;
obj.Results.WP = WPdes.minWS.p;
obj.Results.D2W = D2Wdes.minWS;
if strcmp(p.config,'parallel')
    obj.Results.ComponentWP.EM = WPdes.minWS.EM1;
else
    obj.Results.ComponentWP.EM = WPdes.minWS.EM2;
end
obj.Results.ComponentWP.GT = WPdes.minWS.GTM;
obj.Results.ComponentWP.Bat = WPdes.minWS.bat;
obj.Results.ComponentWP.EM1 = WPdes.minWS.EM1;  % CHECK IF CORRECT
obj.Results.ComponentWP.EM2 = WPdes.minWS.EM2;  % CHECK IF CORRECT
obj.Results.HEPDesign.TW_WSdes = TW_WSdes;
obj.Results.HEPDesign.WPdes = WPdes;
obj.Results.HEPDesign.inputs.m = m;
obj.Results.HEPDesign.AEROdes = AEROdes;
obj.Results.HEPDesign.AC = AC;

%write class 1 weight and mission results

%write necessary inputs to distributed propellers
% diameter of distributed fans
% check tip prop mach => update n if necessary
% engine positions
ElectEngines = obj.InputData.Engines(cellfun(@(en) ~isempty(strfind(en.Motor(1).Type,'Electric')),obj.InputData.Engines));
if ~isempty(ElectEngines)
    d_dp = sqrt(D2Wdes.minWS * M.TOM*9.80665);
    Ndist = length(ElectEngines);
    for idx = 1:Ndist
        eName = removeSpaces(ElectEngines{idx}.Name);
%         omegaR = (ElectEngines{idx}.Fan.RPM/60)*2*pi*d_dp/2;
        maxTipMach = obj.Controller.getSetting('MaxPropTipMach');
        [~,a] = atmosisa(obj.Aircraft.Requirements.Altitude);
%         Mrot = omegaR/a;
        Mcr = obj.Aircraft.Requirements.CruiseMach;
%         tipMach = sqrt(Mcr^2+Mrot^2);
%         if tipMach > maxTipMach
            RPM = sqrt(maxTipMach^2-Mcr^2)*a/(2*pi*d_dp/2)*60;
%         else
%             RPM = ElectEngines{idx}.Fan.RPM;
%         end
        %set fan diameter, set fan RPM
        obj.Aircraft.Parts.(eName).Fan.RPM = RPM;
        obj.Aircraft.Parts.(eName).Fan.Diameter = d_dp;
        %don't update for BLI fan
        if ~strcmpi(ElectEngines{idx}.Location,'Fuselage')
            b = sqrt(obj.Aircraft.ConfigurationParameters.WingAspectRatio*(1/(WSdes.minWS/(M.TOM*9.80665))));
            if rem(idx,2) %odd numbers
                halfWingNo = ceil(idx/2) -1;
                sign = -1;
            else
                halfWingNo = idx/2 -1;
                sign = 1;
            end
            if halfWingNo > 0
                newPosition = 1 - p.geom.dy_tip- halfWingNo*1.05*d_dp/(b/2);
            else
                newPosition = 1 - p.geom.dy_tip;
            end
            currentSpanFrac = ElectEngines{idx}.LocationFracs;
            newSpanFrac = currentSpanFrac;
            %update the position of the distributed fans
            newSpanFrac(2) = sign*newPosition;
            obj.Aircraft.Parts.(eName).LocationFracs = newSpanFrac;
        end
    end
end
if strcmpi(obj.InputData.nonElectEngines{1}.Type,'turboprop')|| strcmpi(obj.InputData.nonElectEngines{1}.Type,'ductedfan')
    d_conv = sqrt(D2Wdes_conv.minWS * M.TOM*9.80665);
    for idx = 1:length(obj.InputData.nonElectEngines)
        eName = removeSpaces(obj.InputData.nonElectEngines{idx}.Name);
%         omegaR = (obj.InputData.nonElectEngines{idx}.Fan.RPM/60)*2*pi*d_conv/2;
        maxTipMach = obj.Controller.getSetting('MaxPropTipMach');
        [~,a] = atmosisa(obj.Aircraft.Requirements.Altitude);
%         Mrot = omegaR/a;
        Mcr = obj.Aircraft.Requirements.CruiseMach;
% %         tipMach = sqrt(Mcr^2+Mrot^2);
%         if tipMach > maxTipMach
            RPM = sqrt(maxTipMach^2-Mcr^2)*a/(2*pi*d_conv/2)*60;
%         else
%             RPM = obj.InputData.nonElectEngines{idx}.Fan.RPM;
%         end
        %set fan diameter, set fan RPM
        obj.Aircraft.Parts.(eName).Fan.RPM = RPM;
        obj.Aircraft.Parts.(eName).Fan.Diameter = d_conv;       
    end

end
end