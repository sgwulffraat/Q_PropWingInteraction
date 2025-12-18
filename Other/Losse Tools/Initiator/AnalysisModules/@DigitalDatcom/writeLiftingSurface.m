function [PHETE, PHETEP, TC] = writeLiftingSurface(obj, LiftingSurface, Xbody, Rbody,Hingelines, fid )
%UNTITLED2 Summary of this function goes here
%   Detailed explanation goes here


switch LiftingSurface.Type
    case 'MainWing' 

        PLOperator = 'WGPLNF';
        AFOperator = 'WGSCHR';
        XW=LiftingSurface.Position(1,1);
        ZW=LiftingSurface.Position(1,3);
        ALIW=LiftingSurface.Twists(1);
        SSPN = LiftingSurface.Span/2;
        
        fprintf(fid, '\n $%s%.2f, %s%.2f, %s%.2f$',   'SYNTHS XW=',XW,'ZW=',ZW,'ALIW=',ALIW);
        
        % twist angle, negative leading edge rotated down; from exposed root to tip
        %keep in mind the wing incidence! since twists are defined as absolute
        %angles in the initiator...
        %if there's a kink
        if obj.Aircraft.ConfigurationParameters.HasKink
            exposedRoot_twist = (max(obj.Aircraft.Parts.Fuselage.Cabins{1}.FloorWidth)/(LiftingSurface.Kink*LiftingSurface.Span))*(LiftingSurface.Twists(2)-LiftingSurface.Twists(1))+LiftingSurface.Twists(1);
        else
            exposedRoot_twist = (max(obj.Aircraft.Parts.Fuselage.Cabins{1}.FloorWidth)/(1*LiftingSurface.Span))*(LiftingSurface.Twists(end)-LiftingSurface.Twists(1))+LiftingSurface.Twists(1);
        end
                
    case 'HorizontalTail'
        
        PLOperator = 'HTPLNF';
        AFOperator = 'HTSCHR';
        XH=LiftingSurface.Position(1,1);
        ZH=LiftingSurface.Position(1,3);
        ALIH=LiftingSurface.Twists(1);
        SSPN = LiftingSurface.Span/2;
        
        fprintf(fid, '\n $%s%.2f, %s%.2f, %s%.2f$',   'SYNTHS XH=',XH,'ZH=',ZH,'ALIW=',ALIH);
        exposedRoot_twist = 0;
    case 'VerticalTail'
        
        PLOperator = 'VTPLNF';
        AFOperator = 'VTSCHR';
        XV=LiftingSurface.Position(1,1);
        ZV=LiftingSurface.Position(1,3);
        SSPN = LiftingSurface.Span;
        
        fprintf(fid, '\n $%s%.2f, %s%.2f$',   'SYNTHS XV=',XV,'ZV=',ZV);
        exposedRoot_twist = 0;
    otherwise
        warning('Unexpected Wing Type. Part Not Modeled in Datcom')
end

% Planform Properties
CHRDR = LiftingSurface.RootChord;
CHRDTP = LiftingSurface.RootChord*prod(LiftingSurface.Tapers);
SSPNE = SSPN-interp1(Xbody,Rbody,LiftingSurface.Position(1,1),'spline');
SAVSI = LiftingSurface.SweepsLE(1);
CHSTAT = 0; % Leading Edge Sweep so fraction of chord is zero

TWISTA = LiftingSurface.Twists(end)-exposedRoot_twist; % twist angle, negative leading edge rotated down; from exposed root to tip
%keep in mind the wing incidence! since twists are defined as absolute
%angles in the initiator...
DHDADI = LiftingSurface.Dihedrals(1);

% Print to file
fprintf(fid, '\n $%s %s%.2f, %s%.2f,', PLOperator,'CHRDR=',CHRDR,'CHRDTP=',CHRDTP);
fprintf(fid, '\n %s%.2f, %s%.2f, %s%.2f,', 'SSPN=',SSPN,'SSPNE=',SSPNE,'SAVSI=',SAVSI);
fprintf(fid, '\n %s%.2f, %s%.2f, %s%.2f,', 'CHSTAT=',CHSTAT,'TWISTA=',TWISTA,'DHDADI=',DHDADI);

% Check if planform has a kink
if length(LiftingSurface.Tapers) > 1
    CHRDBP = LiftingSurface.RootChord*LiftingSurface.Tapers(1);
    SSPNOP = SSPN - LiftingSurface.SectionPositions(2)*SSPN;
    SAVSO = LiftingSurface.SweepsLE(end);
    
    fprintf(fid, '\n %s%.2f, %s%.2f, %s%.2f,', 'CHRDBP=',CHRDBP,'SSPNOP=',SSPNOP,'SAVSO=',SAVSO);
    
    if LiftingSurface.Dihedrals(1,1) ~= LiftingSurface.Dihedrals(1,2)
        DHDADO = LiftingSurface.Dihedrals(1,2);
        fprintf(fid, '\n %s%.2f,','DHDADO=',DHDADO);
    end
end

fprintf(fid, '\n %s$', 'TYPE=1.0');

% Airfoil Properties
[XDAT, YUDAT, YLDAT, PHETE, PHETEP, TC] = createAirfoilDAT(obj, LiftingSurface, Hingelines);
fprintf(fid, '\n $%s %s%.1f,', AFOperator,'NPTS=',length(XDAT));
fprintf(fid, '\n %s','XCORD(1)=');
fprintf(fid, ' %.5f,%.5f,%.5f,%.5f,%.5f,\n', XDAT);
fprintf(fid, '\n %s','YUPPER=');
fprintf(fid, ' %.5f,%.5f,%.5f,%.5f,%.5f,\n', YUDAT);
fprintf(fid, '\n %s','YLOWER=');
fprintf(fid, ' %.5f,%.5f,%.5f,%.5f,%.5f,\n', YLDAT);
fprintf(fid, '\n %s$','TYPEIN=1.0');
end

