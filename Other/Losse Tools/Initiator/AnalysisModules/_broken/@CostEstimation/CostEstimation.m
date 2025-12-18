classdef CostEstimation < AnalysisModule
    %COSTESTIMATION
    
    % Declare properties
    properties
        DataSets    %This field allows the storage of data 
    end
    
    % Declare methods of class that require input (obj on 1st postition)
    methods
        function obj = CostEstimation(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
        end
        userInput(obj)                                                  %This method allows for manual input and help
        classifyData(obj)                                               %This method classifies the input database
        designData(obj)                                                 %This method loads values of design a/c
        regressionModel(obj)                                            %This method generates a regression model
        listPrice(obj)                                                  %This method calculates List Price
        [Price] = partPrice(obj, Model, designPart, PartName,ParNames)  %This method calculates the part Prices
        productionCost(obj)                                             %This method calculates Production Cost
        productionCost_new(obj)                                         %This method calculates Production Cost
        [NRC] = roskamNRC(obj)                                          %This method calculates NRC according to Roskam
        beltramoWeights(obj)
        [RC] = beltramoRC(obj, Q,trueQ)                                 %This method calculates RC according to Beltramo
        operatingCost(obj)                                              %This method calculates the operating cost
    end
    
    % Declare methods of class that require no input = static methods
    methods (Static)
    end
    
end

