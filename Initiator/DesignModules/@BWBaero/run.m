function run(obj)
% This is a terrible function that is a first crude implementation of 
% longitudinal stability and control. It needs to be improved in future
% MTH Brown (2017)

AtmCruise = Atmosphere(obj.Aircraft.Requirements.Altitude);
AtmSea = Atmosphere(0);
WeightResults = obj.Controller.getModuleResults('Class2WeightEstimation');
Class2handle = obj.Controller.getModuleHandle('Class2WeightEstimation');

CLcruise = WeightResults.HarmonicMission.MTOM*AtmCruise.Gravity/(0.5*AtmCruise.Density*obj.Aircraft.Requirements.CruiseSpeed^2*obj.Aircraft.Reference.Area);
CLmax = 0.9*obj.Aircraft.PerformanceParameters.CLmaxClean;     % assumed max linear range CL
CLs = [0 CLcruise CLmax];
GeomHandle = obj.Controller.getModuleHandle('GeometryEstimation');
[~,ClcReq,yDistReq] = GeomHandle.getLiftDistribution(WeightResults.HarmonicMission.MTOM);

% H/g; H = calorific value of fuel
H_g  = obj.Controller.getSetting('FuelHg') * 1000;
relTemp = AtmCruise.Temperature / AtmSea.Temperature;           % Relative temperature
dH_e    = obj.Aircraft.Requirements.Altitude + obj.Aircraft.Requirements.CruiseSpeed^2 / 2 / AtmSea.Gravity;       % Change in energy height
OEF = AtmSea.SpeedOfSound * 3600 / H_g * obj.Aircraft.Requirements.CruiseMach / (obj.Aircraft.PerformanceParameters.SFC / sqrt(relTemp));
Range = obj.Aircraft.Requirements.Range*1000;

LDmax = obj.Aircraft.PerformanceParameters.LDmax;   
cruiseLDinitial = 0.866 * LDmax;

AVLHandle = obj.Controller.getModuleHandle('AVLVLM');
FileId = randstr(10);
AVLHandle.Data.FileId = FileId;

AVLVLMinput.OffDesignCruise = 0;
AVLVLMinput.SavePrevResults = 1;
obj.Controller.removeModuleInput('AVLVLM');
obj.Controller.resetModule('AVLVLM');
obj.Controller.writeModuleInput('AVLVLM',AVLVLMinput);
obj.Controller.runModule('AVLVLM');
obj.Controller.removeModuleInput('AVLVLM');
clear AVLResults
% Inputs.aeroResults = obj.Controller.getModuleResults('AVLVLM');
AVLResults = obj.Controller.getModuleResults('AVLVLM').('DesignCruise');

DragResults.CDi = AVLResults.Cruise.CD;
DragResults.CD = AVLResults.Cruise.CL / cruiseLDinitial;
DragResults.CL = AVLResults.Cruise.CL;

if WeightResults.CGfly(2,1) > AVLResults.Cruise.Xnp
    InitialFeasible = false;
else
    InitialFeasible = true;
end
%  InitialFeasible = false;
MainWing = obj.Aircraft.findPart('MainWing');
Engines =  obj.Aircraft.findPart('Engine');

MainWing.SweepsLE = 27.6701;
MainWing.reset;

scaling(1) = 1;
scaling(2) = 0.1;
scaling(3) = 0.1;

DesVec0 = [MainWing.SweepsLE MainWing.Sections(1).Twist MainWing.Sections(2).Twist];
% DesVec0 = 1;

lb = [10 -50 -50];
ub = [60 50 50];


MTOMtol = WeightResults.HarmonicMission.MTOM*0.001;
DiffMax = 1.0;
DiffMin = 0.1;
ConTol  = 0.0001;
StepTol = 0.001;

options = optimoptions('fmincon','FiniteDifferenceType','forward','Algorithm','active-set','Display','iter-detailed','FunctionTolerance',MTOMtol,'DiffMaxChange',DiffMax,'DiffMinChange',DiffMin,'ConstraintTolerance',ConTol,'StepTolerance',StepTol,'PlotFcns','@optimplotx','PlotFcns',{@optimplotfunccount...
    ,@optimplotfval,@optimplotfirstorderopt,@optimplotconstrviolation});

[x] = fmincon(@(x) WeightObjective(x,scaling,obj,MainWing,WeightResults,Class2handle,CLs,cruiseLDinitial,DragResults,dH_e,OEF,Range,H_g,InitialFeasible),DesVec0,[],[],[],[],lb,ub,@(c) PMconstraint(c,scaling,obj,WeightResults,CLs,MainWing,Engines),options);

if ~InitialFeasible
    InitialFeasible = true;
    DesVec0 = x;
    [x] = fmincon(@(x) WeightObjective(x,scaling,obj,MainWing,WeightResults,Class2handle,CLs,cruiseLDinitial,DragResults,dH_e,OEF,Range,H_g,InitialFeasible),DesVec0,[],[],[],[],lb,ub,@(c) PMconstraint(c,scaling,obj,WeightResults,CLs,MainWing,Engines),options);
end

sweep = x(1)*scaling(1);
twistRoot = x(2)*scaling(2);
twistTip = x(3)*scaling(3);

MainWing.SweepsLE = sweep;
MainWing.Sections(1).Twist = twistRoot;
MainWing.Sections(2).Twist = twistTip;
MainWing.Twists(1) = twistRoot;
MainWing.Twists(2) = twistTip;
obj.Aircraft.ConfigurationParameters.RootTwist = twistRoot;
obj.Aircraft.ConfigurationParameters.TipTwist = twistTip;
MainWing.reset;


% allow custom run of AVL and save the design cruise results
AVLVLMinput.OffDesignCruise = 1;
AVLVLMinput.SavePrevResults = 1;

% Run avl for the mach ranges as multiple mach numbers not yet implemented in AVLVLM module
AVLVLMinput.Mach = obj.Aircraft.Requirements.CruiseMach;
AVLVLMinput.Altitude = obj.Aircraft.Requirements.Altitude;
AVLRunName = strcat('Mach',strrep(num2str(obj.Aircraft.Requirements.CruiseMach),'.',''),'RunMode','CG');
AVLVLMinput.RunMode = 'CG';
AVLVLMinput.Trimmed = false;
AVLVLMinput.CG = WeightResults.CGfly;
AVLVLMinput.CL = CLs;
% AVLVLMinput.WeightMethod = WeightMethod;
obj.Controller.removeModuleInput('AVLVLM');
obj.Controller.resetModule('AVLVLM');
obj.Controller.writeModuleInput('AVLVLM',AVLVLMinput);
obj.Controller.runModule('AVLVLM');
obj.Controller.removeModuleInput('AVLVLM');
clear AVLResults
% Inputs.aeroResults = obj.Controller.getModuleResults('AVLVLM');
AVLResults = obj.Controller.getModuleResults('AVLVLM').(AVLRunName);


for idCG = 1:size(AVLVLMinput.CG,1)
    for idCL = 1:length(CLs)
        CmAVL(idCG,idCL) = AVLResults.(strcat('CG',num2str(idCG)')){idCL}.Cm;
        XnpAVL(idCG,idCL) = AVLResults.(strcat('CG',num2str(idCG)')){idCL}.Xnp;
        alpha(idCG,idCL) = AVLResults.(strcat('CG',num2str(idCG)')){idCL}.Alpha;
    end
end

[MAC,xMAC] = MainWing.meanAeroChord(true);
CLalpha = mean(diff(AVLVLMinput.CL)./deg2rad(diff(alpha(1,:))));
for e = 1:length(Engines)
    kn = -2.5;
    if Engines{e}.Position(1) > (xMAC(1)+0.25*MAC)
        ln = - (Engines{e}.Position(1)+Engines{e}.Nacelle.Section.Chord-(xMAC(1)+0.25*MAC));
    else
        ln = (xMAC(1)+0.25*MAC) - Engines{e}.Position(1);
    end
    XnpNacelle(e) = kn*(2*Engines{e}.Nacelle.Outer)^2*ln/(obj.Aircraft.Reference.Area*MAC*CLalpha);
end

Xnp = (XnpAVL-xMAC(1))/MAC + sum(XnpNacelle);
Cm = CmAVL + CLs.*((AVLVLMinput.CG(:,1)-xMAC(1))/MAC -Xnp);   % Torenbeek E-43
figure()
plot(Cm',[CLs;CLs]','x-')
xlabel('C_m [-]')
ylabel('C_L untrimmed [-]')
legend('Fore CG','Aft CG','location','SouthWest')

figure()
plot(Xnp',[CLs;CLs]','x-')
hold on
plot(repmat(([WeightResults.CGfly(1,1) WeightResults.CGfly(2,1)]-xMAC(1))/MAC,3,1),[CLs;CLs]','--')
xlabel('X/LE MAC [-]')
ylabel('C_L untrimmed [-]')
legend('X neutral point fore CG','X neutral point aft CG','Fore CG','Aft CG','location','South')

try
    AVLVLMinput.Trimmed = true;
    AVLVLMinput.TrimmedException = true;
    % AVLVLMinput.WeightMethod = WeightMethod;
    obj.Controller.removeModuleInput('AVLVLM');
    obj.Controller.resetModule('AVLVLM');
    obj.Controller.writeModuleInput('AVLVLM',AVLVLMinput);
    obj.Controller.runModule('AVLVLM');
    obj.Controller.removeModuleInput('AVLVLM');
    % Inputs.aeroResults = obj.Controller.getModuleResults('AVLVLM');
    AVLResults2 = obj.Controller.getModuleResults('AVLVLM').(AVLRunName);
    
    for idCG = 1:size(AVLVLMinput.CG,1)
        for idCL = 1:length(CLs)
            ElevDef(idCG,idCL) = AVLResults2.(strcat('CG',num2str(idCG)')){idCL}.Trim.elevator;
        end
    end
catch
    AVLVLMinput.Trimmed = true;
    AVLVLMinput.TrimmedException = false;
    % AVLVLMinput.WeightMethod = WeightMethod;
    obj.Controller.removeModuleInput('AVLVLM');
    obj.Controller.resetModule('AVLVLM');
    obj.Controller.writeModuleInput('AVLVLM',AVLVLMinput);
    obj.Controller.runModule('AVLVLM');
    obj.Controller.removeModuleInput('AVLVLM');
    % Inputs.aeroResults = obj.Controller.getModuleResults('AVLVLM');
    AVLResults2 = obj.Controller.getModuleResults('AVLVLM').(AVLRunName);
    
    for idCG = 1:size(AVLVLMinput.CG,1)
        for idCL = 1:length(CLs)
            ElevDef(idCG,idCL) = AVLResults2.(strcat('CG',num2str(idCG)')){idCL}.Trim.elevator;
        end
    end
end

figure()
plot([CLs;CLs]',ElevDef','x-')
xlabel('C_L trimmed [-]')
ylabel('Elevator deflection [deg]')
legend('Fore CG','Aft CG','location','SouthWest')

% first run of AVL
obj.Controller.removeModuleInput('AVLVLM');
AVLDir = strcat('External',filesep,'AVL',filesep);
obj.Controller.AnalysisModules.AVLVLM.ModuleInput = [];
[Input,airfoilList,controlList] = AVLHandle.createInput(AVLDir);
AVLHandle.writeAirfoils(AVLDir,airfoilList);
deflections = zeros(1,length(controlList));
inputFile = [FileId '_aircraft.avl'];
Input.Mach = obj.Aircraft.Requirements.CruiseMach;
Input.OffDesignCruise = 0;
AVLHandle.writeInput(Input,AVLDir,inputFile);
tic
results = AVLHandle.runAVL('Cl',Input,AVLDir,inputFile,CLcruise,controlList,deflections,false);
toc

figure()
plot(yDistReq,ClcReq,'r')
hold on
plot(results.Surfaces.MainWing.Y,results.Surfaces.MainWing.Clc,'g.-')
plot(results.Surfaces.Fuselage.Y,results.Surfaces.Fuselage.Clc,'b.-')
ylabel('C_{l}c [-]')

yyaxis right
plot(results.Surfaces.MainWing.Y,results.Surfaces.MainWing.Cl,'c--')
plot(results.Surfaces.Fuselage.Y,results.Surfaces.Fuselage.Cl,'c--')
xlabel('y [m]')
ylabel('C_{l} [-]')
legend('C_{l}c eliptical','C_{l}c_{fus}','C_{l}c_{wing}','C_{l}')


% determine airfoils to be optimised
fus = obj.Aircraft.findPart('Fuselage');
AF = fus.Airfoils;
AFlastY = AF(end).Position(2);
AFid = arrayfun(@(x) x.Position(2)<=fus.Diameter/2 & x.Position(2)>0,AF);
AF(~AFid) = [];

AFy = arrayfun(@(x) x.Position(2),AF);
ClcAF = interp1(yDistReq,ClcReq,[AFy AFlastY],'spline');

if strcmpi(fus.LEtype,'Loose')
    desVec = cell2mat(arrayfun(@(x) x.NoseShapePar,AF,'UniformOutput',false));
else
    desVec = [];
end

if strcmpi(fus.TEtype,'Loose') || strcmpi(fus.TEtype,'LooseStraight')
    desVec = [desVec cell2mat(arrayfun(@(x) x.TailShapePar,AF,'UniformOutput',false))];
else
    desVec = desVec;
end

AFtwist = 0;
WingTwist = 0;

desVec = [desVec AFtwist WingTwist];

scaling = desVec;
desVec0 = ones(1,length(scaling));

scaling(end-1:end) = [1 1];
desVec0(end-1:end) = [0 0];

lb = 0.8*ones(1,length(scaling));
ub = 1.2*ones(1,length(scaling));

options = optimoptions('fminunc','DiffMinChange',1e-1,'PlotFcns','@optimplotx','PlotFcns',{@optimplotfunccount...
    ,@optimplotfval,@optimplotfirstorderopt});

% [x] = fminunc(@(x) distObjective(x,scaling,ClcAF,obj,fus,AFid,Input,AVLHandle,AVLDir,inputFile,FileId,CL,airfoilList,controlList,deflections),desVec0,options);

% options = optimoptions('particleswarm','PlotFcns','@pswplotbestf');
%
% [x] = particleswarm(@(x) distObjective(x,scaling,ClcAF,obj,fus,AFid,Input,AVLHandle,AVLDir,inputFile,FileId,CL,airfoilList,controlList,deflections),length(desVec0),lb,ub);

% x= desVec0;
% [J] = distObjective(x,scaling,ClcAF,obj,fus,AFid,Input,AVLHandle,AVLDir,inputFile,FileId,CL,airfoilList,controlList,deflections)

obj.Results.CLouter = results.Surfaces.MainWing.CL * (obj.Aircraft.Reference.Area/MainWing.Area);
obj.Controller.resetModule('AVLVLM');
GeomInput.WingSweep = MainWing.SweepsLE;
obj.Controller.writeModuleInput('GeometryEstimation',GeomInput);

run@DesignModule(obj)
end

function [J] = distObjective(desVec,scaling,ClcAF,obj,fus,AFid,Input,AVLHandle,AVLDir,inputFile,FileId,CL,airfoilList,controlList,deflections)

updatedAF = [];

if strcmpi(fus.LEtype,'Loose')
    noAF = sum(AFid);
    noParN = length(fus.Airfoils(1).NoseShapePar);
    NoseShapePar = reshape(desVec(1:noAF*noParN).*scaling(1:noAF*noParN),noParN,[])';
    j = 0;
    for i = 1:length(fus.Airfoils)
        if AFid(i)
            j = j+1;
            fus.Airfoils(i).NoseShapePar = NoseShapePar(j,:);
            delete([AVLDir FileId '_' fus.Airfoils(i).Name '*.dat']);
            updatedAF = [updatedAF {fus.Airfoils(i).Name}];
        end
    end
end

if strcmpi(fus.TEtype,'Loose') || strcmpi(fus.TEtype,'LooseStraight')
    noParT = length(fus.Airfoils(1).TailShapePar);
    TailShapePar = reshape(desVec(noAF*noParN+1:end-2).*scaling(noAF*noParN+1:end-2),noParT,[])';
    j = 0;
    for i = 1:length(fus.Airfoils)
        if AFid(i)
            j = j+1;
            fus.Airfoils(i).TailShapePar = TailShapePar(j,:);
        end
    end
end

try
    obj.BWBairfoilIntersection(obj)
catch
    keyboard
end
AVLHandle.writeAirfoils(AVLDir,updatedAF);

Input.Surface(1).Angle = desVec(end)*scaling(end);
Input.Surface(2).Section(5).Ainc = desVec(end-1)*scaling(end-1);
Input.Surface(2).Section(6).Ainc = desVec(end)*scaling(end);
AVLHandle.writeInput(Input,AVLDir,inputFile);

results = AVLHandle.runAVL('Cl',Input,AVLDir,inputFile,CL,controlList,deflections,false);

AFid(end) = true;
AFy = arrayfun(@(x) x.Position(2),fus.Airfoils(AFid));
ClcAct = interp1(results.Surfaces.Fuselage.Y,results.Surfaces.Fuselage.Clc,AFy,'spline');

err = abs(ClcAct-ClcAF);

% J = sum(err);

% J = results.CD;
J = abs(results.Cm);

% figure(87)
% hold on
% plot(J,1,'r+')

end

function MTOM = WeightObjective(desVec,scaling,obj,MainWing,WeightResults,Class2Handle,CLs,cruiseLDinitial,DragResults,dH_e,OEF,Range,H_g,InitialFeasible)

if InitialFeasible
sweep = desVec(1)*scaling(1);
twistRoot = desVec(2)*scaling(2);
twistTip = desVec(3)*scaling(3);

MainWing.SweepsLE = sweep;
MainWing.Sections(1).Twist = twistRoot;
MainWing.Sections(2).Twist = twistTip;
MainWing.Twists(1) = twistRoot;
MainWing.Twists(2) = twistTip;
MainWing.reset;

Res = Class2Handle.getBWBairframeWeight(MainWing);
WwingNew = Res.Mass;
WwingOld = WeightResults.Parts.MainWing.Mass;
OEMnew = WeightResults.OEM - (WwingOld-WwingNew);

AVLVLMinput.OffDesignCruise = 1;
AVLVLMinput.SavePrevResults = 0;
% Run avl for the mach ranges as multiple mach numbers not yet implemented in AVLVLM module
AVLVLMinput.Mach = obj.Aircraft.Requirements.CruiseMach;
AVLVLMinput.Altitude = obj.Aircraft.Requirements.Altitude;
AVLRunName = strcat('Mach',strrep(num2str(obj.Aircraft.Requirements.CruiseMach),'.',''),'RunMode','CG');
AVLVLMinput.RunMode = 'CG';
AVLVLMinput.Trimmed = false;
AVLVLMinput.CG = WeightResults.TotalCGHarmonic;
AVLVLMinput.CL = CLs(2);

obj.Controller.removeModuleInput('AVLVLM');
obj.Controller.resetModule('AVLVLM');
obj.Controller.writeModuleInput('AVLVLM',AVLVLMinput);
obj.Controller.runModule('AVLVLM');
obj.Controller.removeModuleInput('AVLVLM');
clear AVLResults
% Inputs.aeroResults = obj.Controller.getModuleResults('AVLVLM');
AVLResults = obj.Controller.getModuleResults('AVLVLM').(AVLRunName);
CDiNew = AVLResults.CG1.CD;

CDnew = DragResults.CD - (DragResults.CDi-CDiNew);
cruiseLD = DragResults.CL/CDnew;

lostRange = 0.8 * dH_e * cruiseLD;
rangePar = OEF * cruiseLD;
missionFF  = (Range + lostRange) / (H_g * rangePar + 0.5 * (Range + lostRange));% Wf_mission/Wto

FMmissionOld = WeightResults.HarmonicMission.FFMission * WeightResults.HarmonicMission.MTOM;

missionFM = FMmissionOld *  missionFF/WeightResults.HarmonicMission.FFMission;

FM = missionFM + WeightResults.HarmonicMission.FFReserve*WeightResults.HarmonicMission.ZFM;

MTOM = OEMnew + FM + WeightResults.HarmonicMission.PLM;

deltaWingMass = WwingOld-WwingNew;
deltaLD = cruiseLD - cruiseLDinitial;
% disp('objective')

else
    MTOM = 0;
end
end

function [C,Ceq] = PMconstraint(desVec,scaling,obj,WeightResults,CLs,MainWing,Engines)

sweep = desVec(1)*scaling(1);
twistRoot = desVec(2)*scaling(2);
twistTip = desVec(3)*scaling(3);

MainWing.SweepsLE = sweep;
MainWing.Sections(1).Twist = twistRoot;
MainWing.Sections(2).Twist = twistTip;
MainWing.Twists(1) = twistRoot;
MainWing.Twists(2) = twistTip;
MainWing.reset;

% allow custom run of AVL and save the design cruise results
AVLVLMinput.OffDesignCruise = 1;
AVLVLMinput.SavePrevResults = 0;

% Run avl for the mach ranges as multiple mach numbers not yet implemented in AVLVLM module
AVLVLMinput.Mach = obj.Aircraft.Requirements.CruiseMach;
AVLVLMinput.Altitude = obj.Aircraft.Requirements.Altitude;
AVLRunName = strcat('Mach',strrep(num2str(obj.Aircraft.Requirements.CruiseMach),'.',''),'RunMode','CG');
AVLVLMinput.RunMode = 'CG';
AVLVLMinput.Trimmed = false;
AVLVLMinput.CG = WeightResults.CGfly(2,:);
AVLVLMinput.CL = CLs(2:3);
% AVLVLMinput.WeightMethod = WeightMethod;
obj.Controller.removeModuleInput('AVLVLM');
obj.Controller.resetModule('AVLVLM');
obj.Controller.writeModuleInput('AVLVLM',AVLVLMinput);
obj.Controller.runModule('AVLVLM');
obj.Controller.removeModuleInput('AVLVLM');
clear AVLResults
% Inputs.aeroResults = obj.Controller.getModuleResults('AVLVLM');
AVLResults = obj.Controller.getModuleResults('AVLVLM').(AVLRunName);


for idCG = 1:size(AVLVLMinput.CG,1)
    for idCL = 1:length(AVLVLMinput.CL)
        Cm(idCG,idCL) = AVLResults.(strcat('CG',num2str(idCG)')){idCL}.Cm;
        XnpAVL(idCG,idCL) = AVLResults.(strcat('CG',num2str(idCG)')){idCL}.Xnp;
        alpha(idCG,idCL) = AVLResults.(strcat('CG',num2str(idCG)')){idCL}.Alpha;
% Cm(idCG,idCL) = AVLResults.(strcat('CG',num2str(idCG)')).Cm;
%         XnpAVL(idCG,idCL) = AVLResults.(strcat('CG',num2str(idCG)')).Xnp;
%         alpha(idCG,idCL) = AVLResults.(strcat('CG',num2str(idCG)')).Alpha;
    end
end

[MAC,xMAC] = MainWing.meanAeroChord(true);
CLalpha = diff(AVLVLMinput.CL)/deg2rad(diff(alpha));
for e = 1:length(Engines)
    kn = -2.5;
    if Engines{e}.Position(1) > (xMAC(1)+0.25*MAC)
        ln = - (Engines{e}.Position(1)+Engines{e}.Nacelle.Section.Chord-(xMAC(1)+0.25*MAC));
    else
        ln = (xMAC(1)+0.25*MAC) - Engines{e}.Position(1);
    end
    XnpNacelle(e) = kn*(2*Engines{e}.Nacelle.Outer)^2*ln/(obj.Aircraft.Reference.Area*MAC*CLalpha);
end

Xnp = (min(XnpAVL)-xMAC(1))/MAC + sum(XnpNacelle);
C = (WeightResults.CGfly(2,1)-xMAC(1))/MAC - Xnp;

% C = max(max(Cm));
Ceq = [];
% disp('Constraint')

end
