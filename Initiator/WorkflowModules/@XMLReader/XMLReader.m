classdef XMLReader < WorkflowModule
    %XMLREADER Gets data from the XML file and creates aircraft parts
    
    properties
        ModuleInputs
    end
    
    methods
        function obj = XMLReader(controllerHandle)
            obj = obj@WorkflowModule(controllerHandle);
        end
    end
    
    methods (Access = protected)
        paxNumber = setMissions(obj,Missions)
        [] = setParts(obj,Parts)
        [] = setAircraft(obj,Aircraft,paxNumber)
        [] = determineEngineType(obj,Properties)
        [] = setModuleInputs(obj,ModuleInputs)
        
        [] = readPartData(obj,InitiatorPart,XMLPart);
        [Part] = makePart(obj,Part,Type,Parent,Properties);
    end
    
    methods (Static)
        result = toStruct(h,xpath)
    end
    
end