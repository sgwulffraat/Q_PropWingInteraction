function  getDesign(self)

%get relevant data for the aerodynamic module
% and write to file

Class2 = self.Controller.getModuleResults('Class2WeightEstimation');
Class1 = self.Controller.getModuleResults('Class1Hybrid');
Class2Handle = self.Controller.getModuleHandle('Class2WeightEstimation');

%Parts
engines = self.Aircraft.findPart('Engine');
Wing =  self.Aircraft.findPart('MainWing');
IB = false;
WT = false;

if length(engines)== 2
    loc = engines{1}.LocationFracs(2); % spanwise location fraction
    if abs(loc)>0.99
        WT = true;
        engine_wt = engines{1,1};
    else
         IB = true;
         engine_ib = engines{1,1};
    end   
elseif length(engines)== 4
    IB = true;
    WT = true;
    engine_ib = engines{1,1};
    engine_wt = engines{1,3};
end


% inboard propeller geometry
if IB
    Fan1 = engine_ib.Fan ; 
    ib.B = Fan1.NoBlades;
    ib.R = Fan1.Diameter/2;
    ib.pitch = 55;%Fan1.BladePitch;
    ib.rR_hub = Fan1.SpinnerFanRatio;
    ib.RPM = Fan1.RPM;
    ib.rR = Fan1.RadialPositions;
    ib.cR = Fan1.ChordDistribution;
    ib.theta = Fan1.PitchDistribution;
    ib.blade_name = 'N250'; %Fan1.BladeName;        SET TO N250
    ib.airfoils = 1;    % indicates if blade airfoils are available 0 if false

    ib_loc = engine_ib.Position-Wing.Position;
    ib_loc_fracs = engine_ib.LocationFracs;
    ib.x = ib_loc(1);
    ib.y = abs(ib_loc(2));
    ib.z = ib_loc_fracs(4)*ib.R*2;
else
    ib = [];
end


if WT
    Fan2 = engine_wt.Fan ; 

    % wingtip mounted propeller geometry
    wt.B = Fan2.NoBlades;
    wt.R = Fan2.Diameter/2;
    wt.pitch = 55; %Fan2.BladePitch;
    wt.rR_hub = Fan2.SpinnerFanRatio;
    wt.RPM = Fan2.RPM;
    wt.rR = Fan2.RadialPositions;
    wt.cR = Fan2.ChordDistribution;
    wt.theta = Fan2.PitchDistribution;
    wt.blade_name = 'N250'; %Fan2.BladeName;
    wt.airfoils = 1; %indicates if blade airfoils are available

    wt_loc = engine_wt.Position - Wing.Position;
    wt_loc_fracs = engine_wt.LocationFracs;
    wt.x = wt_loc(1);
    wt.y = abs(wt_loc(2));
    wt.z = wt_loc_fracs(4)*wt.R*2;
    
else
    wt = [];
end


% wing
tip = length(Wing.Sections);
wing.b = Wing.Span;
wing.c_r = Wing.Sections(1,1).Chord;
wing.c_t = Wing.Sections(1,tip).Chord;
wing.le_t =  Wing.Sections(1,tip).Position(1) - Wing.Sections(1,1).Position(1) ; % chordwise shift in le towards tip
wing.alpha = self.Controller.AnalysisModules.AVLVLM.Results.DesignCruise.CLPullup.Alpha;
wing.sec1 = Wing.Sections(1,1).Position;
wing.sec3 =  Wing.Sections(1,tip).Position;
wing.upper = Wing.Sections(1,1).Upper;
wing.lower = Wing.Sections(1,1).Lower;
wing.airfoil = Wing.Sections(1,1).Name;


% pull up conditions
fc.alt = self.Aircraft.Requirements.Altitude +3000*0.3048;
fc.M = self.Aircraft.Requirements.CruiseMach + 0.04;
[rho,a,~,mu]=ISAtmosphere(fc.alt);
fc.rho = rho;
fc.a = a;
fc.mu = mu;
fc.Vinf = fc.M*fc.a;

% get engine rpms
%get engine thrust
%Tc = Class1.HEPDesign.AEROdes.minWS.cr.Tc;             %thrust coefficient, per prop, Tc = T_dp/(rho*v_inf^2*D*2) [-]
%Tc_conv = Class1.HEPDesign.AEROdes.minWS.cr.Tc_conv;   %thrust coefficient, per prop, Tc_conv = T/(rho*v_inf^2*D*2) [-]
%rho = Class1.HEPDesign.inputs.m.cr.rho;
%c = Class1.HEPDesign.inputs.m.cr.v;
%D = wt.R*2;
%D_conv = ib.R*2;
%T = Tc*rho*v^2*D*2;
%T_conv = Tc_conv*rho*v^2*D_conv*2;


% store data in structure
data.fc = fc;
data.wing = wing;
data.ib = ib;
data.wt = wt;



%Write design data to temporary file
save('../Data/Temp/Temp_design', 'data');
% fldr = sprintf('../Data/Design/Modified/%s', folder);
% 
% %create folder
% if ~exist(fldr, 'dir')
%        mkdir(fldr)
% end
% 
% name_base = erase(data.name,'.xml');
% name = sprintf('%s/%s_%s_%.3f_%.4f_%.2f_%.3f',fldr,name_base,mod, phi, A_ratio,yb, CD);
% save_name = sprintf('%s_.mat',name); 
% save(save_name, 'data')



end 
