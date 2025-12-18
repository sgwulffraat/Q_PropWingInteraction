classdef Input < I3.Base
    
    methods (Abstract = true)
        str = getString(self)
    end
    
    methods
        function self = Input(varargin)
            self = self@I3.Base(varargin{:});
        end
    end
    
    methods (Static, Access = protected)
        function str = getAllStrings(inputArray)
            nInputs = length(inputArray);
            strings = cell(1, nInputs);
            for i = 1:nInputs
                strings{i} = inputArray(i).getString;
            end
            str = [strings{:}];
        end
    end
end
