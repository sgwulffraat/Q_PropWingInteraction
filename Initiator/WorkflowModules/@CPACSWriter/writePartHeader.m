function [partXPath,partName,partUID] = writePartHeader(obj,part,modelXPath)
%WRITEPARTHEADER

h = obj.InternalData.CPACSHandle;

partType = class(part);
switch partType
    case {'Wing','Connector'}
        container = 'wings';
        cpacsType = 'wing';
    case 'Fuselage'
        container = 'fuselages';
        cpacsType = 'fuselage';
    case 'Engine'
        container = 'engines';
        cpacsType = 'engine';
    case 'LandingGear'
        if ~tixiCheckElement(h, [modelXPath '/landingGear'])
            tixiCreateElement(h, modelXPath, 'landingGear')
        end
        modelXPath = [modelXPath '/landingGear'];
        switch part.Type
            case 'MainGear'
                container = 'mainGears';
                cpacsType = 'mainGear';
            case 'NoseGear'
                container = 'noseGears';
                cpacsType = 'noseGear';
            otherwise
                partXPath = '';
                partName = '';
                partUID = '';
                obj.showMessage([part.Name ' not written to CPACS!']);
                return
        end
        
    otherwise
        partXPath = '';
        partName = '';
        partUID = '';
        obj.showMessage([part.Name ' not written to CPACS!']);
        return
end

if ~tixiCheckElement(h,[modelXPath '/' container])
    tixiCreateElement(h,modelXPath,container);
    partNum = 1;
else
    partNum = tixiGetNamedChildrenCount(h,[modelXPath '/' container],cpacsType) + 1;
end

tixiCreateElementAtIndex(h,[modelXPath '/' container],cpacsType,partNum);
partXPath = [modelXPath '/' container '/' cpacsType '[' num2str(partNum) ']'];

% id
partUID = obj.getUID(part.Name);
tixiAddTextAttribute(h,partXPath,'uID',partUID);

% symmetry
if isprop(part,'Symmetric') && part.Symmetric
    tixiAddTextAttribute(h,partXPath,'symmetry','x-z-plane');
end

% name
partName = part.Name;
tixiAddTextElement(h,partXPath,'name',partName);

% parent
if ischar(part.Location)
    location = part.Location;
    pIdx = ismember(obj.InternalData.AllNames, location);
    parentPart = obj.InternalData.AllParts{pIdx};
else
    location = part.Location.Name;
    parentPart = part.Location;
end
parentUID = obj.getUID(location);

if ~isempty(part.ParentUID)
    parentUID = part.ParentUID;
end

if ~strcmp(partUID,parentUID)
    tixiAddTextElement(h,partXPath,'parentUID',parentUID);
end

% transformation
obj.writePlacement(h,partXPath,'transformation',part,parentPart);

end
