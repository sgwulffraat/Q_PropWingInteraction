function run(obj)

hasAilerons = 1;
hasFlaps = 1;
hasElevators = 1;

% Hard coded values
Ail_In = 0.7; %Inboard aileron position
Ail_Out = 0.9; % Outboard aileron position
Ail_Chr = 0.15; % Aileron chord percentage
Ail_Def_UP = 20; % Aileron upper deflection angle
Ail_Def_DW = -20; % Aileron lower deflection angle
Ail_DELTAL =round(linspace(Ail_Def_UP,Ail_Def_DW,9)); % Aileron Deflection angles
Ail_DELTAR =fliplr(Ail_DELTAL);

Elev_In = 0.2; %Inboard aileron position
Elev_Out = 0.9; % Outboard aileron position
Elev_Chr = 0.2; % Aileron chord percentage
Elev_HingeLine = 1 - Elev_Chr + 0.05;
Elev_Def_UP = 20; % Aileron upper deflection angle
Elev_Def_DW = -20; % Aileron lower deflection angle
Elev_DELTA =round(linspace(Elev_Def_UP,Elev_Def_DW,9)); % Aileron Deflection angles

%% clean DATCOM directory
DATCOMDir = strcat('External',filesep,'DATCOM',filesep);


% Create a unique file id 
FileId = randstr(10);

delete([DATCOMDir '*.INP']);
delete([DATCOMDir 'datcom.txt']);
delete([DATCOMDir 'datcom.out']);
delete([DATCOMDir 'for013.dat']);
delete([DATCOMDir 'for014.dat']);

% Digital DATCOM Settings
if isempty(fieldnames(obj.ModuleInput))
    LOOP = 2.0;
    MACH = 0.27;
    NMACH = length(MACH);
    ALT = 0;
    NALT = length(ALT);
    ALSCHD = -10:2:14;
    NALPHA = length(ALSCHD);
    STMACH=0.9;
    TSMACH=1.4;
    TR=1.0;
    ROUGFC=0.25E-3;
else
    LOOP = 2.0;
    MACH = obj.ModuleInput.Mach;
    NMACH = length(MACH);
    ALT = obj.ModuleInput.Altitude;
    NALT = length(ALT);
    ALSCHD = obj.ModuleInput.Alpha;
    NALPHA = length(ALSCHD);
    STMACH=0.9;
    TSMACH=1.4;
    TR=1.0;
    ROUGFC=0.25E-3;
end


% CHECK for different parts of the aircraft.
MainWing = obj.Aircraft.findPart('MainWing');
Fuselage = obj.Aircraft.findPart('Fuselage');
HorizontalTail = obj.Aircraft.findPart('horizontaltail');
VerticalTail = obj.Aircraft.findPart('verticaltail');

if ~isempty(fieldnames(obj.ModuleInput)) && ~obj.ModuleInput.RunFuselage
    hasFuselage = false;
elseif isempty(Fuselage)
    hasFuselage = false;
else
    hasFuselage = true;
end

if ~isempty(fieldnames(obj.ModuleInput)) && ~obj.ModuleInput.RunHTail
    hasHorizontalTail = false;
elseif isempty(HorizontalTail)
    hasHorizontalTail = false;
else
    hasHorizontalTail = true;
end

if ~isempty(fieldnames(obj.ModuleInput)) && ~obj.ModuleInput.RunVTail
    hasVerticalTail = false;
elseif isempty(VerticalTail)
    hasVerticalTail = false;
else
    hasVerticalTail = true;
end

% Set Reference Values for Datcom
SREF = obj.Aircraft.Reference.Area;
CBARR = obj.Aircraft.Reference.Chord;
BLREF = obj.Aircraft.Reference.Span;

Class2 = obj.Controller.getModuleResults('Class2WeightEstimation');

% Set Synth parameters
XCG=Class2.TotalCGHarmonic(1,1);
ZCG=Class2.TotalCGHarmonic(1,3);

% Create Input file
InputFile = strcat(DATCOMDir, FileId, '.INP');
fid = fopen(InputFile,'w+');

% Output Settings
fprintf(fid, '%s',   'DIM M'); % M or FT
fprintf(fid, '\n%s',   'DERIV RAD');  % RAD or DEG
fprintf(fid, '\n%s',   'DAMP'); % Used to Calculate Dynamic derivatives
fprintf(fid, '\n%s',   'PART');

% Flight Conditions
fprintf(fid, '\n $%s%.2f, %s%.1f,','FLTCON LOOP=',LOOP);
fprintf(fid, '\n  %s%.1f, %s', 'NMACH=',NMACH,'MACH(1)=');
fprintf(fid, '%.2f,', MACH);
fprintf(fid, '\n %s%.1f, %s', 'NALT=',NALT,'ALT(1)=');
fprintf(fid, '%.2f,', ALT);
fprintf(fid, '\n %s%.1f, %s', 'NALPHA=',NALPHA,'ALSCHD(1)=');
fprintf(fid, ' %.1f,%.1f,%.1f,%.1f,%.1f,\n', ALSCHD);
fprintf(fid, ' %s%.2f, %s%.2f, %s%.2f$', 'STMACH=',STMACH,'TSMACH=',TSMACH,'TR=',TR);

% Reference Values
fprintf(fid, '\n $%s%.2f, %s%.2f, %s%.2f, %s%.2E$',   'OPTINS SREF=',SREF,'CBARR=',CBARR,'BLREF=',BLREF,'ROUGFC=',ROUGFC);
fprintf(fid, '\n $%s%.2f, %s%.2f,',   'SYNTHS XCG=',XCG,'ZCG=',ZCG);
fprintf(fid, '\n %s, %s$', 'SCALE=1.0','VERTUP=.TRUE.');

% Print fuselage parameters to input file
if hasFuselage
    
    XFuse = Fuselage.CenterAirfoil(:,1)';
    ZU = Fuselage.CenterAirfoil(:,2)';
    ZL = Fuselage.CenterAirfoil(:,3)';
    
    NX = 18;
    beta=linspace(0,pi,NX)';
    
    % Parameters for Digital DATCOM
    Xbody=(0.5*(1-cos(beta)))*XFuse(1,end);
%     Xbody = linspace(0,XFuse(1,end),NX);
    ZUbody = interp1(XFuse,ZU,Xbody,'spline');
    ZLbody = interp1(XFuse,ZL,Xbody,'spline');

    
    Rbody = griddata(Fuselage.Surface.OML.X,Fuselage.Surface.OML.Z,Fuselage.Surface.OML.Y,Xbody,(ZUbody+ZLbody)/2,'natural');
%     Rbody = (ZUbody-ZLbody)/2; % Assuming a cylindrical fuselage
%     Sbody = (ZUbody-ZLbody).*Rbody*pi;
%     Pbody = 2*pi.*sqrt(((ZUbody-ZLbody).^2+Rbody.^2)./2);
    BLN = Fuselage.NoseShapeFactor*Fuselage.Length;
    BLA = Fuselage.TailShapeFactor*Fuselage.Length;
    BNOSE = 2;
    BTAIL = 2;
    
    ITYPE = 1;           %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%% CHECK VALUES FOR THIS
    
    fprintf(fid, '\n $%s%.2f,',   'BODY NX=',NX);
    fprintf(fid, '\n %s','X(1)=');
    fprintf(fid, ' %.3f,%.3f,%.3f,%.3f,%.3f,\n', Xbody);
    fprintf(fid, '\n %s','R(1)=');
    fprintf(fid, ' %.4f,%.4f,%.4f,%.4f,%.4f,\n', Rbody);
    
%     
	fprintf(fid, '\n %s','ZU(1)=');
    fprintf(fid, ' %.3f,%.3f,%.3f,%.3f,%.3f,\n', ZUbody);
    fprintf(fid, '\n %s','ZL(1)=');
    fprintf(fid, ' %.3f,%.3f,%.3f,%.3f,%.3f,\n', ZLbody);
%     
    % If error occurs in Datcom, Comment out the following to approximate
    % the fuselage as a cylinder and not an ellipse
% 	fprintf(fid, '\n %s','S(1)=');
%     fprintf(fid, ' %.3f,%.3f,%.3f,%.3f,%.3f,\n', Sbody);
%     fprintf(fid, '\n %s','P(1)=');
%     fprintf(fid, ' %.3f,%.3f,%.3f,%.3f,%.3f,\n', Pbody);
    

    fprintf(fid, '\n %s%.2f, %s%.2f,', 'BNOSE=',BNOSE,'BLN=',BLN);
    fprintf(fid, '\n %s%.2f, %s%.2f,', 'BTAIL=',BTAIL,'BLA=',BLA);
    fprintf(fid, '\n %s%.1f, %s$', 'ITYPE=',ITYPE,'METHOD=1.0');

else
    % Dummy Values to Calculate SSPNE when no fuselage is present
    Xbody = [0 100];
    Rbody = [0 0];
    ZUbody = [0 0];
end

% Print Main Wing parameters to input file

[PHETE_Main, PHETEP_Main] = writeLiftingSurface(obj, MainWing, Xbody, Rbody, 0.5, fid);


fprintf(fid, '\n%s','SAVE');


if hasAilerons
    % Data Structure needed for Asymmetrical flaps/ailerons
    %  $ASYFLP STYPE=4.0, NDELTA=9.0,
    %          DELTAL(1)=-32.0,-20.0,-10.0,-5.0,0.0,5.0,10.0,20.0,32.0,
    %          DELTAR(1)=32.0,20.0,10.0,5.0,0.0,-5.0,-10.0,-20.0,-32.0,
    %          SPANFI=4.63, SPANFO=7.32,
    %          PHETE=0.05228,
    %          CHRDFI=0.57, CHRDFO=0.37$

    % Add ailerons based on 70% to 90% of the span, and aft of the rear spar if
    % possible 20% of the chord

    LEPos(1,:) = getPosOnLeadingEdge(MainWing,Ail_In);
    TEPos(1,:) = getPosOnTrailingEdge(MainWing,Ail_In);
    LEPos(2,:) = getPosOnLeadingEdge(MainWing,Ail_Out);
    TEPos(2,:) = getPosOnTrailingEdge(MainWing,Ail_Out);

    SPANFI = LEPos(1,2);
    SPANFO = LEPos(2,2);
    CHRDFI = (TEPos(1,1)-LEPos(1,1))*Ail_Chr;
    CHRDFO = (TEPos(2,1)-LEPos(2,1))*Ail_Chr;

    fprintf(fid, '\n $%s%.2f, %s%.1f,','ASYFLP STYPE=4.0, NDELTA=',length(Ail_DELTAL));
    fprintf(fid, '\n %s','DELTAL(1)=');
    fprintf(fid, ' %.1f,%.1f,%.1f,%.1f,%.1f,\n', Ail_DELTAL);
    fprintf(fid, '\n %s','DELTAR(1)=');
    fprintf(fid, ' %.1f,%.1f,%.1f,%.1f,%.1f,\n', Ail_DELTAR);
    fprintf(fid, '\n %s%.2f, %s%.2f,', 'SPANFI=',SPANFI,'SPANFO=',SPANFO);
    fprintf(fid, '\n %s%.2f, %s%.2f,', 'CHRDFI=',CHRDFI,'CHRDFO=',CHRDFO);
    fprintf(fid, '\n %s%.5f$', 'PHETE=',PHETE_Main);

    fprintf(fid, '\n%s','CASEID WING_BODY_AILERONS');
else
    fprintf(fid, '\n%s','CASEID WING_BODY');
end

% Write parameters for horizontal tail
if hasHorizontalTail
    [PHETE_HTP, PHETEP_HTP, TC_HTP] = writeLiftingSurface(obj, HorizontalTail, Xbody, Rbody,Elev_HingeLine, fid );
    if hasElevators
% Data Structure for Datcom
%          $SYMFLP FTYPE=1.0,
%          NDELTA=9.0, DELTA(1)=-20.0,-15.0,-10.0,-5.0,0.0,5.0,10.0,13.0,16.0,
%          SPANFI=0.21,   SPANFO=2.81,
%          CHRDFI=0.59,  CHRDFO=0.31,
%          PHETE=0.0522, PHETEP=0.0523,
%          CB=0.26,      TC=0.091,         NTYPE=1.0$

            LEPos(1,:) = getPosOnLeadingEdge(HorizontalTail,Elev_In);
            TEPos(1,:) = getPosOnTrailingEdge(HorizontalTail,Elev_In);
            LEPos(2,:) = getPosOnLeadingEdge(HorizontalTail,Elev_Out);
            TEPos(2,:) = getPosOnTrailingEdge(HorizontalTail,Elev_Out);

            SPANFI = LEPos(1,2);
            SPANFO = LEPos(2,2);
            CHRDFI = (TEPos(1,1)-LEPos(1,1))*Elev_Chr;
            CHRDFO = (TEPos(2,1)-LEPos(2,1))*Elev_Chr;
            
            CB = (Elev_Chr+Elev_HingeLine-1)*mean([(TEPos(1,1)-LEPos(1,1)), (TEPos(2,1)-LEPos(2,1))]);
            TC = TC_HTP*mean([(TEPos(1,1)-LEPos(1,1)), (TEPos(2,1)-LEPos(2,1))]);
            
            fprintf(fid, '\n%s','NEXT CASE');
            fprintf(fid, '\n $%s%.2f, %s%.1f,','SYMFLP FTYPE=1.0, NDELTA=',length(Elev_DELTA));
            fprintf(fid, '\n %s','DELTA(1)=');
            fprintf(fid, ' %.1f,%.1f,%.1f,%.1f,%.1f,\n', Elev_DELTA);
            fprintf(fid, '\n %s%.2f, %s%.2f,', 'SPANFI=',SPANFI,'SPANFO=',SPANFO);
            fprintf(fid, '\n %s%.2f, %s%.2f,', 'CHRDFI=',CHRDFI,'CHRDFO=',CHRDFO);
            fprintf(fid, '\n %s%.5f, %s%.5f,', 'PHETE=',PHETE_HTP, 'PHETEP=',PHETEP_HTP);
            fprintf(fid, '\n %s%.5f, %s%.5f, %s$', 'CB=',CB, 'TC=',TC,'NTYPE=1.0');
    end
end

% Write parameters for vertical tail
if hasVerticalTail
    writeLiftingSurface(obj, VerticalTail, Xbody, ZUbody,0, fid );
end

if hasVerticalTail && hasHorizontalTail
    fprintf(fid, '\n%s','CASEID WING_BODY_TAIL');
elseif hasHorizontalTail && ~hasVerticalTail
    fprintf(fid, '\n%s','CASEID WING_BODY_HTP');
elseif hasVerticalTail && ~hasHorizontalTail
    fprintf(fid, '\n%s','CASEID WING_BODY_VTP');
else
    
end
    

fclose(fid);

InitiatorDir = cd(DATCOMDir);
TxtFile = strcat('datcom.txt');

% In order to run Datcom a text file with the input filename needs to be
% used
fid = fopen(TxtFile, 'w+');
fprintf(fid,'%s%s', FileId,'.INP');
fclose(fid);

if ispc
    [~,~] = jsystem(strcat('datcom.exe < ',TxtFile));
else
    [~,~] = jsystem(strcat(['./datcom_' computer('arch') ' < '],TxtFile));
end
% Import results to MATLAB
data = datcomimport('datcom.out', true, 0);


for i = 1:length(data)
    obj.Results.(data{i}.case) = data{i};
end


cd(InitiatorDir);



run@AnalysisModule(obj);
end
