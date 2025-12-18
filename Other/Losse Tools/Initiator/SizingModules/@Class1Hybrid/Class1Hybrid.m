classdef Class1Hybrid < SizingModule
    %Class1Hybrid Calculates the Wingloading and powerloading + class 1
    %weight for hybrid aircraft
    
    properties (GetObservable, Access = private)
        WeightResults
        InputData
        Requirements
        Regulations
    end
    
    properties (Access = private)
       MissRes = struct;
       MissionCases = struct;
    end
        
    methods
        function obj = Class1Hybrid(controllerHandle)
            obj = obj@SizingModule(controllerHandle);
        end
        
        %% Load XML file with regulations
        function Regulations = get.Regulations(obj)
            if isempty(obj.Regulations)
                h = tixiOpenDocument(fullfile('Settings','regulations.xml'));
                AllRegulations = XMLReader.toStruct(h,'/regulations');

                Regulations = struct;
                for i = 1:length(AllRegulations.regulation)
                    name = strrep(strrep(AllRegulations.regulation{i}.name,'-','_'),'.','_');
                    Regulations.(name) = AllRegulations.regulation{i}.value;
                end
            else
                Regulations = obj.Regulations;
            end
        end
    end
       
    methods (Access = private)  % Hybrid aircraft methods
        HybridClass1Sizing(obj)
        [a,p,m,const,s,f,MA_in] = InputHybrid(obj)
        [class1WeightResults] = estimateClass1Weight(obj)
        [s,WPdes] = estimateClass1Missions(obj,a,p,m,const,s,f,MA_in,class1WeightResults,WPdes,WSdes,AEROdes,TW_WSdes)
        [M,MA,s,aircraft,WPdes] = missionEstimationHybrid(obj,missionNumber,MA_in,a,p,m,const,s,f,WPdes,WSdes,AEROdes,TW_WSdes)
        [M,MA,s,aircraft,WPdes] = MissionAnalysisClass1Hybrid(obj,a,p,m,const,s,f,MA_in,WPdes,WSdes,AEROdes,TW_WSdes)
        [M,MA,DOHmiss,DOHtot] = ComputeWeights(obj,a,m,p,f,s,c,aircraft,PL,MA,OEM_in,WPdes,TW_WSdes,AEROdes)

    end
    %hybrid functions in separate folder External/HybridClass1
    
end


