function [ok,errMessage] = checkAllParts(obj)
%CHECKALLPARTS Checks all parts by attempting to generate them

AllParts = obj.findPart('AllParts');


ok = false;
for i = 1:length(AllParts)
    errMessage = [];
    try
        AllParts{i}.getGeometry;
    catch Exception
        errMessage = Exception.message;
        break
    end
    ok = true;
end

% Calculate reference values, if not present
if ok && isempty(fieldnames(obj.Reference))
    MainWings = obj.findPart('MainWing',true);
    Canards = obj.findPart('Canard',true);
    Fuselage = obj.findPart('Fuselage');
    Sref = sum(cellfun(@(W) W.planform, MainWings)) + ...
        sum(cellfun(@(W) W.planform, Canards));
    MAC = MainWings{1}.meanAeroChord;
    
    
    if isa(Fuselage,'Fuselage') && strcmp(obj.Type,'OvalBlendedWingBody')
        FuseWingArea = Fuselage.planform;
        MAC = (MAC*Sref + Fuselage.meanAeroChord*FuseWingArea)/(Sref + FuseWingArea);
    end
    Span = sqrt(Sref * obj.ConfigurationParameters.WingAspectRatio);
    
    obj.Reference.Area = Sref;
    obj.Reference.Chord = MAC;
    obj.Reference.Span = Span;
end

end