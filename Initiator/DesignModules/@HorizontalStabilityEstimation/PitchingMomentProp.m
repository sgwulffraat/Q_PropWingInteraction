function CMProp = PitchingMomentProp(obj,MAC,FlapChord,FlapDeflection,CL_Slipstream,XCG,ZCG,CL_alpha_Slipstream,PropNormCoeff,PropThrustCoeff)
ExtendedChord = sqrt(((MAC-FlapChord)+cosd(FlapDeflection)*FlapChord)^2 + (sind(FlapDeflection)*FlapChord)^2);
CMProp =    ExtendedChord/MAC*(-0.25 + 0.32*FlapChord/MAC) * (1+0.2*(1-sqrt(2)*sind(FlapDeflection)))*CL_Slipstream + (-0.25*(ExtendedChord/MAC-1))*CL_alpha_Slipstream +(XCG-obj.AircraftData.PropellerX)/MAC*PropNormCoeff - (obj.AircraftData.PropellerZ-ZCG)/MAC*PropThrustCoeff - (0.05+0.5*(ExtendedChord/MAC-1))*CL_alpha_Slipstream;
% Sec1 = ExtendedChord/MAC*(-0.25 + 0.32*FlapChord/MAC)
% Sec2 = (1+0.2*(1-sqrt(2)*sind(FlapDeflection)))*CL_Slipstream
% Sec3 = (-0.25*(ExtendedChord/MAC-1))*CL_alpha_Slipstream
% Sec4 = (XCG-obj.AircraftData.PropellerX)/MAC*PropNormCoeff
% Sec5 = (obj.AircraftData.PropellerZ-ZCG)/MAC*PropThrustCoeff
% Sec6 = (0.05+0.5*(ExtendedChord/MAC-1))*CL_alpha_Slipstream 
end