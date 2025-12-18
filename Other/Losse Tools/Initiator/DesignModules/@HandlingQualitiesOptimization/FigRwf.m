% Digitized Roskam Figure 4.1
% Wing fuselage interference factor

function [Rwf,Reynolds,Aero] = FigRwf(Aero,obj)
Fuselage = obj.Aircraft.findPart('Fuselage');
% Reference graph 
ReferenceParameter = [0.25;0.4;0.6;0.7;0.8;0.85;0.9];

CorrelationCurve(1,:) = [1.06083	1.06636	1.06912	1.07281	1.07558	1.07189	1.06544	1.05714	1.04147	1.00092	0.948387	0.929032	0.926267	0.923502	0.921659	0.923502	0.922581];
CorrelationCurve(2,:) = [1.01843	1.02028	1.02396	1.02857	1.03594	1.04885	1.05806	1.05622	1.047	1.01475	0.999078	0.98341	0.978802	0.976959	0.975115	0.973272	0.974194];
CorrelationCurve(3,:) = [0.978802	0.980645	0.982488	0.98894	0.995392	1.00829	1.01935	1.03134	1.03594	1.03041	1.02304	1.01475	1.01475	1.01475	1.01382	1.01475	1.01475];
CorrelationCurve(4,:) = [0.953917	0.95576	0.959447	0.964055	0.971429	0.98341	0.995392	1.00829	1.0129	1.0129	1.01198	1.01382	1.01382	1.01382	1.01475	1.01382	1.01475];
CorrelationCurve(5,:) = [0.923502	0.926267	0.928111	0.934562	0.941014	0.952995	0.964055	0.97788	0.98894	1.00092	1.01198	1.0129	1.01382	1.01382	1.01382	1.01475	1.01475];
CorrelationCurve(6,:) = [0.901382	0.903226	0.906912	0.910599	0.917972	0.930876	0.941935	0.95576	0.970507	0.988018	1.00553	1.01475	1.01382	1.0129	1.01475	1.01475	1.01382];
CorrelationCurve(7,:) = [0.864516	0.868203	0.870968	0.875576	0.882028	0.894009	0.908756	0.920737	0.938249	0.974194	0.996313	1.0129	1.0129	1.01382	1.01475	1.01475	1.01382];
  
% Interpolate for given Mach Number
CorrelationCurve = interp1(ReferenceParameter,CorrelationCurve,Aero.Mach.Cruise,'linear','extrap');
      

% x = Fuselage Reynolds number  Mu must be changed to the value from the
% Initiator
Aero.Mu = 1.460e-5;                                                        %m^2/s
x = (Aero.Density.Cruise*Aero.Mach.Cruise*Aero.SpeedOfSound.Cruise*...
    Fuselage.Length)/Aero.Mu;
Reynolds = x;
% Interpolate for given Fuselage Reynolds number
xAxis = [2.94E+06	3.99E+06	4.97E+06	6.95E+06	1.00E+07	1.49E+07	1.98E+07	2.52E+07	3.02E+07	3.92E+07	5.15E+07	8.08E+07	1.02E+08	1.52E+08	2.51E+08	5.06E+08	1.00E+09] ; 
Rwf = interp1(xAxis,CorrelationCurve,x,'linear','extrap');
end