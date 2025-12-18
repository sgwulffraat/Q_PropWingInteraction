
function [WingLoading, varargout] = landingDistanceConstraintTorenbeek(obj)
% Calculates the maximum WingLoading for a required landing distance.
% Methods used in this function are from Roskam (p1, Ch.3)

LandingDistance = obj.Requirements.LandingDistance;
hland = ft2m(50); %screen height 50 ft)
density  = obj.InputData.TakeOffATM.Density;
CLmax = obj.InputData.CLmaxLanding;
MLM = obj.WeightResults.HarmonicMission.MLM;
MTOM = obj.WeightResults.HarmonicMission.MTOM;
EngineType = obj.InputData.EngineType;
noseWheelBrake = true;

switch upper(obj.Requirements.AirworthinessRegulations)
    case 'FAR-23'
        fland = 1; %factored landing, 1 for light aircraft!
        a_g = 0.35;
    case 'FAR-25'
        fland = 5/3; %factored landing, 1 for light aircraft!
        switch lower(EngineType) %no thrust reverser, used upper limit because more modern aircraft/brakes
            case 'turboprop'
                a_g = 0.45;
            case 'turbofan'
                a_g = 0.5;
            otherwise
                a_g = 0.45;
        end
        if noseWheelBrake
            a_g = a_g + 0.1;
        end
end

%[-]*[m*kg/m3*m/s2*[-]]/[-] = kg/ms2 = N/m2
WingLoading_Landing = ((LandingDistance/(fland*hland))-10)*(hland*density*9.80665*CLmax)/((1.52/a_g)+1.69);

WingLoading = WingLoading_Landing * (MTOM / MLM);

if nargout == 2
    varargout{1} = ['s_{L} = ' num2str(obj.Requirements.LandingDistance) ' m, C_{L_{max}} = ' num2str(CLmax)];
end

end