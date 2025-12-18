%Function to collect the required data for the aerodynamics module
%Input is the converged initiator controller file
%Output is .mat file that describes the design input for aero module
% and modified controller file writtencoll to data directory
function data = CollectDataQ(file_name, phi, CD, A_ratio, yb, folder)
% phi = 0.25;          % shaft power ratio
% CD = 0.03;    %total thrust in cruise
% A_ratio = 0.8735;   % Disk area ratio A_ib/A_tot

%load original design
%file_name = 'TP_tip_high_02_kink0_ATRairfoil';  
cd .. ;
cd ..;
cd Data;
cd Design;
cd Initiator;
file = sprintf('%s-converged.mat', file_name);
C = load(file);
cd ..;
cd ..;
cd ..
cd Matlab;
cd 'Wing Level';
C = C.C;%obj;
obj.Controller = C;
obj.Aircraft = C.Aircraft;
obj.ModuleInput = [];

%Change engine position
% keep absolute distance between propeller and local leading edge constant
yb_or = obj.Aircraft.Parts.Engine1.LocationFracs(2); % original spanwise location of ib prop as fraction
le_t = obj.Aircraft.Parts.MainWing.Sections(1,2). Position(1) - obj.Aircraft.Parts.MainWing.Sections(1,1). Position(1);
span = obj.Aircraft.Parts.MainWing.Span;
y_prop = obj.Aircraft.Parts.Engine1.Position(2) - obj.Aircraft.Parts.MainWing.Position(2);
x_prop = obj.Aircraft.Parts.Engine1.Position(1) - obj.Aircraft.Parts.MainWing.Position(1);
dxdy = le_t/(span/2); % change in le x position with y
x_le = dxdy * y_prop; % x-wise location of le at original propeller position% original x location of propeller
dx = x_le - x_prop;   % absolute distance le and propeller

y = yb*span/2; % new y location of prop
x_le_ = dxdy * y ;% x location of leading edge at new propeller position
x = x_le_ - dx ; % new x location of propeller

%set new propeller location in ac reference frame
obj.Aircraft.Parts.Engine1.Position(1)  = x +obj.Aircraft.Parts.MainWing.Position(1);
obj.Aircraft.Parts.Engine1.Position(2)  = y ;
obj.Aircraft.Parts.Engine1.LocationFracs(2)  = yb ;
% verical distance is defined by dz/R and is thus dependend on the radius

obj.Aircraft.Parts.Engine2.Position(1)  = x +obj.Aircraft.Parts.MainWing.Position(1);
obj.Aircraft.Parts.Engine2.Position(2)  = -y ;
obj.Aircraft.Parts.Engine2.LocationFracs(2)  = -yb;

try
    [obj, A_ratio_or, P_req] = get_modifiedDesign(obj, phi,A_ratio,CD);
catch
    data =[];
    return
end

obj = obj.Controller;
aircraft = obj.Aircraft;

Class2 = obj.getModuleResults('Class2WeightEstimation');
Class1 = obj.getModuleResults('Class1Hybrid');
Class2Handle = obj.getModuleHandle('Class2WeightEstimation');

%Parts
engines = obj.Aircraft.findPart('Engine');
Wing =  obj.Aircraft.findPart('MainWing');
undercarriage = obj.Aircraft.findPart('LandingGear');
parts.engines = engines;
parts.wing = Wing;
parts.undercarriage = undercarriage;

engine_ib = engines{1,1};
engine_wt = engines{1,4};
Fan1 = engine_ib.Fan ; 
Fan2 = engine_wt.Fan ; 

% Check propeller power required< Shaft Power available *0.8 power setting
SP1 = Class1.HarmonicMission.MTOM * 9.81/ Class1.HEPDesign.WPdes.minWS.s1/2;
SP2 = Class1.HarmonicMission.MTOM * 9.81/ Class1.HEPDesign.WPdes.minWS.s2/2;
if P_req(1)> SP1*0.8 || P_req(2)> SP2*0.8
    data = [];
    return
end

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
ib.y = ib_loc(2);
ib.z = ib_loc_fracs(4)*ib.R*2;

wt.B = Fan2.NoBlades;
wt.R = Fan2.Diameter/2;
wt.pitch = 55; %Fan2.BladePitch;
wt.rR_hub = Fan2.SpinnerFanRatio;
wt.RPM = Fan2.RPM;
wt.rR = Fan2.RadialPositions;
wt.cR = Fan2.ChordDistribution;
wt.theta = Fan2.PitchDistribution;
wt.blade_name = Fan2.BladeName;
wt.airfoils = 1; %indicates if blade airfoils are available

wt_loc = engine_wt.Position - Wing.Position;
wt_loc_fracs = engine_wt.LocationFracs;
wt.x = wt_loc(1);
wt.y = wt_loc(2);
wt.z = wt_loc_fracs(4)*wt.R*2;

tip = length(Wing.Sections);
wing.b = Wing.Span;
wing.c_r = Wing.Sections(1,1).Chord;
wing.c_t = Wing.Sections(1,tip).Chord;
wing.le_t =  Wing.Sections(1,tip).Position(1) - Wing.Sections(1,1).Position(1) ; % chordwise shift in le towards tip
wing.alpha = obj.AnalysisModules.AVLVLM.Results.DesignCruise.Cruise.Alpha;
wing.sec1 = Wing.Sections(1,1).Position;
wing.sec3 =  Wing.Sections(1,tip).Position;
wing.upper = Wing.Sections(1,1).Upper;
wing.lower = Wing.Sections(1,1).Lower;
wing.airfoil = Wing.Sections(1,1).Name;

disp(['Airfoil name is ', wing.airfoil])
%wing.airfoil = 'NACA663-418';
disp(['Changed to ', wing.airfoil])

% pull up conditions
fc.alt = aircraft.Requirements.Altitude +3000*0.3048;
fc.M = aircraft.Requirements.CruiseMach + 0.04;
[rho,a,~,mu]=ISAtmosphere(fc.alt);
fc.rho = rho;
fc.a = a;
fc.mu = mu;
fc.Vinf = fc.M*fc.a;

%set new propeller location in wing reference frame
ib.x = x; %set new propeller x location
ib.y = y; % set new propeller y loaction

data.fc = fc;
data.wing = wing;
data.ib = ib;
data.wt = wt;
data.name = obj.XMLFile;

% check if design is a modified one
or = split(file_name, '_');
phi_or = or{4};
phi_or = str2double(phi_or);
phi_or = phi_or/10;

if abs(phi_or - phi) > 1e-3 || abs(A_ratio_or - A_ratio) > 1e-4 || abs(yb_or -yb)> 1e-3
    data.modified = true; 
    fprintf('phi changed from %.3f to %.3f \n',phi_or, phi) 
    fprintf('Area ratio changed from %.4f to %.4f  \n', A_ratio_or, A_ratio)
    fprintf('Propeller spanwise location changed from %.3f to %.3f  \n', yb_or, yb)
    mod = 'mod'; 
else
        mod = '';
end

% check if the inboard propeller does not cut the fuselage
if data.ib.y - data.ib.R < obj.Aircraft.Parts.Fuselage.Diameter/2 + 0.10
    data = [];
    return
end

%Write aero file to data folder
fldr = sprintf('../../Data/Design/Modified/%s/%s', file_name,folder);

%create folder
if ~exist(fldr, 'dir')
       mkdir(fldr)
end

name_base = erase(data.name,'.xml');
name = sprintf('%s/%s_%s_%.3f_%.4f_%.2f_%.3f',fldr,name_base,mod, phi, A_ratio,yb, CD);
save_name = sprintf('%s_.mat',name); 
save(save_name, 'data')

%Write original file to data folder
save_name = sprintf('%s.mat',name); 
save(save_name, 'obj')

%save(XMLFile, 'data')


end 
