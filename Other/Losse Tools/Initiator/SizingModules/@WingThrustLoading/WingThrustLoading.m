classdef WingThrustLoading < SizingModule
    %WINGTHRUSTLOADING Calculates the Wingloading and Thrustloading
    
    properties (GetObservable, Access = private)
        WeightResults
        InputData
        Requirements
        Regulations
        plotOption = 2; % (0=no plots, 1=main plot only, 2=all plots)
    end
        
    methods
        function obj = WingThrustLoading(controllerHandle)
            obj = obj@SizingModule(controllerHandle);
            obj.DefaultModuleInput.FuelTankVolumeConstraint = 1;
			obj.DefaultModuleInput.TOconstraintEmpiricalFactor = 1.1;
            obj.DefaultModuleInput.MaxSpanConstraintActive = false;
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
    
    methods (Access = private)
        turboFanConstraints(obj)
        propConstraints(obj)
        
        [WingLoading, varargout] = maxCruiseLiftCoefficient(obj)
        [WingLoading, varargout] = landingDistanceConstraint(obj)
        [WingLoading, varargout] = landingDistanceConstraintTorenbeek(obj)
        [WingLoading, varargout] = stallSpeedConstraint(obj,StallSpeed,CLmax)
        [WingLoading, varargout] = maxWingSpanConstraint(obj)
    end    
end


