function readCPACS(obj)
%UNTITLED Summary of this function goes here
%   Detailed explanation goes here

h = tixiOpenDocument(obj.Controller.XMLFile);
XMLfile = obj.toStruct(h,'/');

% Set mission requirements
paxNumber = obj.setMissions(XMLfile.cpacs.toolspecific.initiator.aircraft.missions);

% Set parts
obj.setParts(XMLfile.cpacs.toolspecific.initiator.aircraft.parts);

% Set correct location engines
engines = obj.Aircraft.findPart('Engine',true);
for i = 1:length(engines)
    engineXPath = ['/cpacs/toolspecific/initiator/aircraft/parts/engine[' num2str(i) ']'];
    if tixiCheckAttribute(h, engineXPath, 'name')
        engineName = tixiGetTextAttribute(h, engineXPath, 'name');
    else
        engineName = tixiGetTextElement(h, [engineXPath '/name']);
    end
    
    if tixiCheckElement(h, [engineXPath '/parentUID'])
        pylonUID = tixiGetTextElement(h, [engineXPath '/parentUID']);
        pylonXPath = tixiUIDGetXPath(h, pylonUID);
        engineLocation = tixiGetTextElement(h, [pylonXPath '/parentUID']);
    else
        engineLocation = tixiGetTextElement(h, [engineXPath '/location']);
    end
    
    for j = 1:length(engines)
        if strcmp(engines{j}.Name, engineName)
            engines{j}.Location = engineLocation;
        end
    end
end
tixiCloseDocument(h);

% Set aircraft definition
obj.setAircraft(XMLfile.cpacs.toolspecific.initiator.aircraft,paxNumber);

% determine engine's type
obj.determineEngineType(obj.Aircraft.Parts)

% Write module inputs
obj.setModuleInputs(XMLfile.cpacs.toolspecific.initiator);

% Check if preliminary design is finished
if ~obj.Aircraft.PreliminarySizingCompleted
    if obj.Aircraft.checkAllParts
        obj.Aircraft.PreliminarySizingCompleted = true;
    end
end

% Reset all Design modules
if obj.Aircraft.PreliminarySizingCompleted
    obj.Controller.resetAllModules('DesignModules');
end
end

