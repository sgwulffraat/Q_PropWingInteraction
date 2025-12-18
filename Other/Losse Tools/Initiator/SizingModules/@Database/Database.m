classdef Database < SizingModule
    %DATABASE Module loads and parses all reference data for
    %aircraft and engines from an Excel  database
    
    properties
        AircraftData = struct;
        EngineData = struct;
    end
    
    methods
        function obj = Database(controllerHandle)
            obj = obj@SizingModule(controllerHandle);
        end
        
        function reset(obj)
            obj.AircraftData = struct;
            obj.EngineData = struct;
            reset@SizingModule(obj);
        end
        
       [result] = getReferenceAircraft(obj,var)
       [result] = getReferenceEngine(obj,var)
       [result] = getReferenceEngine2(obj,var1,var2,num,Order)
       generateDB(obj,dirDB,excelFile,ACsheets,Esheets)
       
    end
    
end

