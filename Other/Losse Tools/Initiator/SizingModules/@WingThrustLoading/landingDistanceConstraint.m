function [WingLoading, varargout] = landingDistanceConstraint(obj)
% Calculates the maximum WingLoading for a required landing distance.
% Methods used in this function are from Roskam (p1, Ch.3)

LandingDistance_feet = m2ft(obj.Requirements.LandingDistance);

switch upper(obj.Requirements.AirworthinessRegulations)
    case 'FAR-23'
        V_SL_kts = sqrt(LandingDistance_feet / 0.5136);     % Stallspeed in landing configuration [kts]      
    case 'FAR-25'
        V_A_kts = sqrt(LandingDistance_feet / (0.3*0.6));         % Approach speed in landing configuraiton [kts] note picture in roskam! Sfl = Sl/0.6!!
        V_SL_kts = V_A_kts / 1.23;%% used 1.23 as opposed to the usual 1.3 (Roskam part 1) on request of R. Vos since design id for 1g stall conditions
end

V_SL = kts2ms(V_SL_kts);         % unit conversion to [m/s]

WingLoading_Landing = 0.5 * obj.InputData.TakeOffATM.Density * V_SL^2 * obj.InputData.CLmaxLanding;

WingLoading = WingLoading_Landing * obj.WeightResults.HarmonicMission.MTOM / obj.WeightResults.HarmonicMission.MLM;

if nargout == 2
    varargout{1} = ['s_{L} = ' num2str(obj.Requirements.LandingDistance) ' m'];
end

end