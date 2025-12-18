classdef Material
    %MATERIAL Class containing material properties parsed from XML file
    
    properties
        Name
        
        Density
        PoissonRatio
        
        YoungModulus
        
        TensileYieldStrength
        CompressiveYieldStrength
        
        TensileUltimateStrength
            
        ShearModulus
        ShearStrength
        
        FatigueCycles
        FatigueStrength
        
        CellSize
        
        XMLFile = fullfile('Settings', 'materials.xml');
    end
    
    methods
        function obj = Material(tag)
            % parse material xml file
            h = tixiOpenDocument(obj.XMLFile);
            materialCount = tixiGetNamedChildrenCount(h,'/materials','material');
            for i = 1:materialCount
                xpath = ['/materials/material[' num2str(i) ']'];
                currentTag = tixiGetTextAttribute(h,xpath,'tag');
                if strcmpi(currentTag,tag)
                    materialData = XMLReader.toStruct(h,xpath);
                    break
                end
            end
            if ~exist('materialData','var')
                error(['No material with tag: ' tag ' found in XML file!']);
            end
            xmlPropNames = fieldnames(materialData);
            for i = 1:length(xmlPropNames)
                propName = xmlPropNames{i};
                propName(1) = upper(propName(1));
                if isprop(obj,propName)
                    obj.(propName) = materialData.(xmlPropNames{i});
                end
            end
        end
        function [YieldStrength,UltimateStrength] = getStrength(obj,N)
            if nargin == 1
                N = 0;
            end
%             ratio = obj.TensileYieldStrength/obj.TensileUltimateStrength;
            ratio = 1;
            if N>obj.FatigueCycles(end)
                UltimateStrength = obj.FatigueStrength(end);
            else
                UltimateStrength = interp1(log([1 obj.FatigueCycles]),[obj.TensileUltimateStrength obj.FatigueStrength],log(N));
            end
            YieldStrength = UltimateStrength*ratio;
        end
    end
    
end

