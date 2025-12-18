function WriteCompOutput(obj)

filename = './Validation/ValidationData.xlsx';
[d,f,~] = xlsread(filename,'Initiator Data');

% collect module results
if any(strcmp(fieldnames(obj),'Controller'))
    % weights
    WT = obj.Controller.getModuleResults(obj.Aircraft.WeightMethod);
    % design point
    DesPt = obj.Controller.getModuleResults('WingThrustLoading');
    % aerodynamics
    Aero = obj.Controller.getModuleResults('DragModule');
    ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
    CLcruise = WT.HarmonicMission.MTOM*ATM.Gravity/(0.5*ATM.Density*obj.Aircraft.Requirements.CruiseSpeed^2*obj.Aircraft.Reference.Area);
    try
        CDcruise = interp1(Aero.CL,Aero.CDclean,CLcruise,'spline');
    catch
        DragHandle = obj.Controller.getModuleHandle('DragModule');
        CG = WT.TotalCGHarmonic;
        CDcruise =  DragHandle.DragPolarClean(CLcruise,CG(1));
    end
    ParDrag = obj.Controller.getModuleResults('ParasiteDragEstimation');
    
else
    % weights
    WT = obj.getModuleResults(obj.Aircraft.WeightMethod);
    % design point
    DesPt = obj.getModuleResults('WingThrustLoading');
    % aerodynamics
    Aero = obj.getModuleResults('DragModule');
    ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
    CLcruise = WT.HarmonicMission.MTOM*ATM.Gravity/(0.5*ATM.Density*obj.Aircraft.Requirements.CruiseSpeed^2*obj.Aircraft.Reference.Area);
    try
        CDcruise = interp1(Aero.CL,Aero.CDclean,CLcruise,'spline');
    catch
        DragHandle = obj.getModuleHandle('DragModule');
        CG = WT.TotalCGHarmonic;
        CDcruise =  DragHandle.DragPolarClean(CLcruise,CG(1));
    end
end

% parts
wing = obj.Aircraft.findPart('MainWing');
fus = obj.Aircraft.findPart('Fuselage');
htail = obj.Aircraft.findPart('HorizontalTail');
vtail = obj.Aircraft.findPart('VerticalTail');
engines = obj.Aircraft.findPart('Engine');

if strcmpi(obj.Aircraft.Type, 'BlendedWingBody')
    includeFuselage = true;
else
    includeFuselage = false;
end

[MAC,LEMACX] = wing.meanAeroChord(includeFuselage);
if ~isempty(htail)
    HTarmLength = fus.Length-LEMACX(1)+MAC/4; % definition used in G.E.
    HTVolumeCoeff = htail.Area*HTarmLength/(MAC*obj.Aircraft.Reference.Area);
end
if ~isempty(vtail)
    VTarmLength = fus.Length-LEMACX(1)+MAC/4; % definition used in G.E.
    VTVolumeCoeff = vtail.Area*VTarmLength/(wing.Span*obj.Aircraft.Reference.Area);
end

% weights
n.MTOM = WT.HarmonicMission.MTOM;
n.OEM = WT.OEM;
n.FM = WT.HarmonicMission.FM;
n.FFtotal = WT.HarmonicMission.FFTotal;
% design point
n.WS = DesPt.WS;
if isfield(DesPt,'TW')
    n.TW = DesPt.TW;
else
    n.WP = DesPt.WP;
end
% aero
n.LD_max = Aero.LDmax;
n.CL_LDmax = Aero.CL_LDmax;
n.LD_cruise = CLcruise/CDcruise;
n.CL_cruise = CLcruise;
n.CLmaxClean = obj.Aircraft.PerformanceParameters.CLmaxClean;
n.SwetTotal = ParDrag.SwetTotal;
n.EquivSkinFriction = ParDrag.Cf;
% geometry
n.WingArea = wing.Area;
n.WingSpan = wing.Span;
n.WingMAC = MAC;
n.WingRootChord = wing.RootChord;
n.WingSweepLE = wing.SweepsLE(end);
n.WingTaper = wing.Tapers(end);
n.WingDihedral = wing.Dihedrals(end);
n.WingApex = wing.Position(1);
n.WingWettedArea = wing.surfaceArea;
n.FuselageLength = fus.Length;
n.FuselageDiameter = fus.Diameter;
n.FuselageWettedArea = fus.surfaceArea;
if ~isempty(htail)
    n.HTailArea = htail.Area;
    n.HTailSpan = htail.Span;
    n.HTailMAC = htail.meanAeroChord(false);
    n.HTailRootChord = htail.RootChord;
    n.HTailSweepLE = htail.SweepsLE(end);
    n.HTailTaper = htail.Tapers(end);
    n.HTailDihedral = htail.Dihedrals(end);
    n.HTailApex = htail.Position(1);
    n.HTailWettedArea = htail.surfaceArea;
    n.HTailVolumeCoef = HTVolumeCoeff;
end
if ~isempty(vtail)
    n.VTailArea = vtail.Area;
    n.VTailSpan = vtail.Span;
    n.VTailMAC = vtail.meanAeroChord(false);
    n.VTailRootChord = vtail.RootChord;
    n.VTailSweepLE = vtail.SweepsLE(end);
    n.VTailTaper = vtail.Tapers(end);
    n.VTailCantAngle = vtail.Orientation(1);
    n.VTailWettedArea = vtail.surfaceArea;
    n.VTailVolumeCoef = VTVolumeCoeff;
end
n.EngineDiameter = engines{1}.Diameter;
n.EngineLength = engines{1}.Length;

% Part weights
pts = WT.Parts;
ptField = fieldnames(pts);
for t = 1:length(ptField)
    if isfield(pts.(ptField{t}),'Mass')
        n.(ptField{t}) = pts.(ptField{t}).Mass;
    else
        ptField2 = fieldnames(pts.(ptField{t}));
        for s = 1:length(ptField2)
            n.([ptField{t},ptField2{s}]) = pts.(ptField{t}).(ptField2{s}).Mass;
        end
    end
end




fields = fieldnames(n);
for fl = 1:length(fields)
    parExist = cellfun(@(p) strcmpi(fields(fl),p),f(2:end,1));
    if ~any(parExist)
        f(fl+2:end+1,1) = f(fl+1:end,1);
        f(fl+1,1) = fields(fl);
        d(fl+1:end+1,:) = d(fl:end,:);
        d(fl,:) = zeros(1,size(d,2));
    end
end


nameMatch = cellfun(@(p) strcmpi(obj.Aircraft.Name,p),f(1,2:end));

if any(nameMatch)
    id = find(nameMatch == 1);
    for fl = 1:length(fields)
        parLoc = find(cellfun(@(p) strcmpi(fields(fl),p),f(2:end,1))==1);
        d(parLoc,id) = n.(fields{fl});
    end
else
    id = size(d,2)+1;
    for fl = 1:length(fields)
        parLoc = find(cellfun(@(p) strcmpi(fields(fl),p),f(2:end,1))==1);
        d(parLoc,id) = n.(fields{fl});
    end
    f(1,end+1) = {obj.Aircraft.Name};
end

f(2:end,2:end) = arrayfun(@(r) {r},d);

xlswrite(filename,f)




end