function I = getSystemInertia(obj,WeightResults)
% Get the weight estimation results
SystemsData = WeightResults.Parts.Systems;
AircraftCG = WeightResults.TotalCGHarmonic;

%% General items
% APU
APUWeight = SystemsData.APU.Mass;
% APU location is moved backward in the fuselage (to the tail location)
VTail = obj.Aircraft.findPart('horizontaltail') ;
if ~isempty(VTail)
    VTCG = WeightResults.Parts.VerticalStabiliser.CG;
    APUCG = [VTCG(1) 0 0];
else
    APUCG = [0.90*obj.Aircraft.Parts.Fuselage.Length 0 0];
end
APUInertia = PointMassInertia(obj,APUWeight,APUCG,AircraftCG); 
    
% Electrical
ElectricalWeight = SystemsData.Electrical.Mass;
ElectricalCG = SystemsData.Electrical.CG;
ElectricalInertia = PointMassInertia(obj,ElectricalWeight,ElectricalCG,AircraftCG);

% Flight controls
FlightControlsWeight = SystemsData.FlightControls.Mass;
FlightControlsCG = SystemsData.FlightControls.CG;
FlightControlsInertia = PointMassInertia(obj,FlightControlsWeight,FlightControlsCG,AircraftCG);

% Fuel System
FuelSystemWeight = SystemsData.FuelSystem.Mass;
FuelSystemCG = SystemsData.FuelSystem.CG;
FuelSystemInertia = PointMassInertia(obj,FuelSystemWeight,FuelSystemCG,AircraftCG);

%% Method specific items
% Call the method used
Method = obj.Controller.getSetting('C2WeightMethod');

if strcmp(Method,'Raymer')
    % Air conditioning
    AirConditioningWeight = SystemsData.Airconditioning.Mass;
    AirConditioningCG = SystemsData.Airconditioning.CG;
    AirConditioningInertia = PointMassInertia(obj,AirConditioningWeight,AirConditioningCG,AircraftCG);

    % Anti-ice
    AntiIceWeight = SystemsData.AntiIce.Mass ;
    AntiIceCG = SystemsData.AntiIce.CG ;
    AntiIceInertia = PointMassInertia(obj,AntiIceWeight,AntiIceCG,AircraftCG) ;
    
    % Avionics
    AvionicsWeight = SystemsData.Avionics.Mass ;
    % Avionics are assumed to be in the front of the aircraft
    AvionicsCG = [1 0 0] ;  
    AvionicsInertia = PointMassInertia(obj,AvionicsWeight,AvionicsCG,AircraftCG) ;
    
    % Handling gear
    HandlingGearWeight = SystemsData.HandlingGear.Mass ;
    HandlingGearCG = SystemsData.HandlingGear.CG ;
    HandlingGearInertia = PointMassInertia(obj,HandlingGearWeight,HandlingGearCG,AircraftCG) ;
    
    % Hydraulics
    HydraulicsWeight = SystemsData.Hydraulics.Mass; 
    HydraulicsCG = SystemsData.Hydraulics.CG ;
    HydraulicsInertia = PointMassInertia(obj,HydraulicsWeight,HydraulicsCG,AircraftCG) ;
    
    % Instruments
    InstrumentsWeight = SystemsData.Instruments.Mass ;
    % Instruments are assumed to be in the front of the aircraft
    InstrumentsCG = [1 0 0];
    InstrumentsInertia = PointMassInertia(obj,InstrumentsWeight,InstrumentsCG,AircraftCG) ;

    % Calculate Totals
    I = APUInertia+AirConditioningInertia+AntiIceInertia+...
        AvionicsInertia+ElectricalInertia+FlightControlsInertia+...
        FuelSystemInertia+HandlingGearInertia+ HydraulicsInertia+...
        InstrumentsInertia;
        
elseif strcmp(Method, 'Torenbeek')
    % AirconPressurizationAntiice
    APAWeight = SystemsData.AircoPressurizationAntiIce.Mass;
    APACG = SystemsData.AircoPressurizationAntiIce.CG;
    APAInertia = PointMassInertia(obj,APAWeight,APACG,AircraftCG);
    
    % Instrumentatation
    InstrumentationWeight = SystemsData.Instrumentation.Mass;
    % Instruments are assumed to be in the front of the aircraft
    InstrumentationCG = [1 0 0];
    InstrumentationInertia = PointMassInertia(obj,InstrumentationWeight,InstrumentationCG,AircraftCG);
    
    % Paint
    PaintWeight = SystemsData.Paint.Mass;
    PaintCG = SystemsData.Paint.CG;
    PaintInertia = PointMassInertia(obj,PaintWeight,PaintCG,AircraftCG);
    
    % Calculate Totals
    I = APUInertia+APAInertia+ElectricalInertia+FlightControlsInertia+...
        FuelSystemInertia+InstrumentationInertia+PaintInertia;
    
elseif strcmp(Method,'GD')
    % AirconPressurizationAntiice
    APAWeight = SystemsData.AircoPressurizationAntiIce.Mass;
    APACG = SystemsData.AircoPressurizationAntiIce.CG;
    APAInertia = PointMassInertia(obj,APAWeight,APACG,AircraftCG);
    
    % Instrumentatation
    InstrumentationWeight = SystemsData.Instrumentation.Mass;
    % Instruments are assumed to be in the front of the aircraft
    InstrumentationCG = [1 0 0];
    InstrumentationInertia = PointMassInertia(obj,InstrumentationWeight,InstrumentationCG,AircraftCG);
    
    % Oxygen
    OxygenWeight = SystemsData.Oxygen.Mass;
    OxygenCG = SystemsData.Oxygen.CG;
    OxygenInertia = PointMassInertia(obj,OxygenWeight,OxygenCG,AircraftCG);
    
    % Paint
    PaintWeight = SystemsData.Paint.Mass;
    PaintCG = SystemsData.Paint.CG;
    PaintInertia = PointMassInertia(obj,PaintWeight,PaintCG,AircraftCG);
    
    % Calculate Totals
    I = APUInertia+APAInertia+ElectricalInertia+FlightControlsInertia+...
        FuelSystemInertia+InstrumentationInertia+OxygenInertia+...
        PaintInertia;
end
end