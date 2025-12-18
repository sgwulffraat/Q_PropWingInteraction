function run(obj)
%RUN Run method of the XMLReader module

% Read input XML file, and convert to a Matlab struct
h = tixiOpenDocument(obj.Controller.XMLFile);
if tixiCheckElement(h, '/cpacs')
    
    tixiCloseDocument(h); 
    obj.readCPACS
    
else
    XMLfile = obj.toStruct(h,'/');
    tixiCloseDocument(h);

    % Set mission requirements
    paxNumber = obj.setMissions(XMLfile.initiator.aircraft.missions);

    % Set parts
    obj.setParts(XMLfile.initiator.aircraft.parts);

    % Set aircraft definition
    obj.setAircraft(XMLfile.initiator.aircraft,paxNumber);

    % determine engine's type
    obj.determineEngineType(obj.Aircraft.Parts)

    % Write module inputs
    obj.setModuleInputs(XMLfile.initiator);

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

run@Module(obj);

end