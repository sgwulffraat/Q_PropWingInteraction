classdef Cargo < Part
    
    properties (SetObservable, GetObservable)
        Type

        % ULD-specific properties
        ULDType
    end
    
    properties (Dependent = true, SetObservable, GetObservable, SetAccess = private)
        ULDData
    end
    
    properties (Access = private)
        XMLFile = fullfile('Settings','cargo.xml');
        ULDXMLData
    end
    
    properties (Access = private, Constant = true)
        CargoTypes = {'Bulk','ULD'};
    end
    
    methods
        function obj = Cargo(name,controllerHandle)
            obj = obj@Part(name,controllerHandle);
        end
        
        function set.Type(obj,val)
            if ismember(val,obj.CargoTypes)
                obj.Type = val;
            else
                error('Invalid cargo type!');
            end
        end
                
        function data = get.ULDData(obj)
            if isempty(obj.ULDXMLData)
                h = tixiOpenDocument(obj.XMLFile);
                AllULDData = XMLReader.toStruct(h,'/containers');
                AllULDData = AllULDData.container;
                
                found = false;
                for i = 1:length(AllULDData)
                    if strcmpi(AllULDData{i}.name,obj.ULDType)
                        obj.ULDXMLData = AllULDData{i};
                        found = true;
                        break
                    end
                end
                
                if ~found
                    error(['Specified ULD type' obj.ULDType ' is not found in cargo.xml!']);
                end
            end
            data = obj.ULDXMLData;
        end
                
    end
    
    methods (Access = protected)
        generate(obj)
    end
    
end

