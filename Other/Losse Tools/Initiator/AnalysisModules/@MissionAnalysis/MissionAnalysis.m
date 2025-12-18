classdef MissionAnalysis < AnalysisModule
    %PERFORMANCE Implements the MissionAnalysis module

    properties
        number % counter for the mission that is being analyzed
        MissionName % name of the mission that is being analyzed
    end
    
    % Declare methods of class that require input (obj on 1st postition)
    methods
        function obj = MissionAnalysis(controllerHandle)
            obj = obj@AnalysisModule(controllerHandle);
        end        
        [VR,V2] = rotationspeed(obj,Inputs)                                                     % This method calculates the rotationspeed for a certain takeoff mass
        [R,S] = takeoff(obj,Inputs,S,VR,Vef,Abort)                                              % This method simulates the takeoff phase 
        [R,S] = climb(obj,Inputs,S,cruiseAltitude,V2,CruiseScenario)                            % This method simulates the climb phase
        [R,S] = cruise(obj,Inputs,S,Range,MissionFuel,CruiseScenario,climbInterval,mode,FF)     % This method simulates the cruise phase
        [R,S] = descent(obj,Inputs,S,endaltitude)                                               % This method simulates the descent phase
        [R,S] = landing(obj,Inputs,S)                                                           % This method simulates the landing phase
        [R,S] = hold(obj,Inputs,S,loiterTime)                                                   % This method simulates the loiter phase
        [results] = mission(obj,Range,Mach,Altitude,ZFM,FM,Inputs,mode,ExtendedMission)         % This method runs an entire mission
    end
    
    % Declare methods of class that require no input = static methods
    methods (Static)     
        [CO2eqCO2,CO2eqH2O,CO2eqNOx] = emissions(Wfb,altitude)                                      % This method calculates the CO2 equivalent emission at a certain altitude
        
        function err = WTmethod(Tavail,Tmax,Mach,ATM,BPR)
            Tsl = staticThrustConversion(Tavail,'Mach',Mach,ATM,BPR);
            err = Tsl - Tmax;
        end
    end
    methods
        handle = plotMission(obj,S,Inputs)                                                          % This method plots the mission altitude and mass
        handle = plotPayloadRange(obj, masses, results)
    end
end

