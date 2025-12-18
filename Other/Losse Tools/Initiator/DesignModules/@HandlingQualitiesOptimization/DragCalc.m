function [CDf,CDi] = DragCalc(obj,HT,Aero,AircraftData)
%% This function computes both Parasite and Induced Drag for the tailplane
Wing = obj.Aircraft.findPart('MainWing');
Tail = obj.Aircraft.findPart('HorizontalTail');
%% Aerodynamic parameters
ReTransition = obj.Controller.getSetting('ReTransition');              % Critical Reynolds number (transition)
%% Calculation of the updated tail arm 
% Determine the location of the wing LEMAC 
[MAC, MACpos] = Wing.meanAeroChord;
LEMACorig = MACpos(1);
% determine how much the wing has been shifted from its original location
WingShift = HT.Wing.Apex - Wing.Position(1);
% move the LEMAC from original location(determined by Wing.meanAeroChord) to new location
LEMAC = LEMACorig + WingShift;
% Determine the moment arm of the tail between aerodynamic centers (assumed at 0.25MAC)
Lh = HT.MAC_QCposition(1) - (LEMAC + 0.25*MAC);
%% Obtain the c.g location for harmonic mission
CGlocation = (AircraftData.WeightResults.TotalCGHarmonic(1)-LEMAC)/MAC;
%% Aerodynamic Center - For now is a call to an existing function
[Aero] = AeroParam(obj,Aero,AircraftData,HT);
%% Calculation of Induced Drag Component of the Horizontail Tail (In cruise)
[CDi,CLht] = InducedDrag(Aero,Lh,CGlocation,obj,MAC,HT,AircraftData);
%% Calculation of Parasite Drag
Data = obj.getData;
[CDf] = ParasiticDrag(obj,HT,ReTransition,Tail,Aero,Data);


end

