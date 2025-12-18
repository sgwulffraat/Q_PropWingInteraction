function [ SideForceData ] = CreateLateralDistribution(obj, AllParts, WeightData, SpeedTakeOff, ClimbpropEff )
%% One side engines inoperative
sumXCLvbS = 0;
sumYCLvbS = 0;
sumCLvbS = 0;
Meng = 0;
sumxT = 0;
sumT = 0;

for i = 1:length(AllParts)
    if strcmp(AllParts{i}.Type,'VerticalTail')
        CurrentPart = AllParts{i};
        EqTail = CurrentPart.equivalentWing;
        X = FuselageWeightEstimation.SparsX(CurrentPart);
        pos = mean(X);
        CLvbeta = 2*pi/(1+(3/(EqTail.S*cosd(EqTail.Sweep(0.25)))));
        sumXCLvbS = sumXCLvbS + pos*CLvbeta*EqTail.S;
        sumYCLvbS = sumYCLvbS + EqTail.MACLEPosition(2)*CLvbeta*EqTail.S;
        sumCLvbS = sumCLvbS + CLvbeta*EqTail.S;
    end
    if isa(AllParts{i},'Engine');
        CurrentPart = AllParts{i};
        x = CurrentPart.Position(1);
        y = CurrentPart.Position(2);
        switch CurrentPart.Type
                case 'TurboFan'
                    T = CurrentPart.Thrust;
                case {'TurboProp', 'DuctedFan'}
                    T = ClimbpropEff*(CurrentPart.Power/SpeedTakeOff) ;   %Max trust determination (end takeoff run as discussed with Martijn)...
        end                                                                  % eff*power/flightspeed
        if y > 0 % Take only all engines on one side of aircraft
            Meng = Meng + T*y;
        end
        sumxT = sumxT + x*T;
        sumT = sumT + T;
    end
    if strcmp(obj.Aircraft.Type, 'DUUC')
        % Implemented by Nick van den Dungen (2016)
        % It is assumed that ONE ducted fan system is equivalant to the
        % vertical tail
        FlightConditions.FlightMode = 'TakeOff';
        FlightConditions.Airspeed   = SpeedTakeOff;
        FlightConditions.Altitude   = 0;
        HTeffData = GeometryEstimation.getHTailEffectiveness(obj, FlightConditions,[]);
        CLvbeta = HTeffData.CLalpha;
        Engine = obj.Aircraft.Parts.Engine1;
        Svproj = Engine.Nacelle.getRevProperties.Sproj;
        pos = Engine.Pylon.Position(1)+Engine.Pylon.RootChord*0.5;  % Assumption
        sumXCLvbS = sumXCLvbS + pos*CLvbeta*Svproj;
        sumYCLvbS = sumYCLvbS + Engine.Nacelle.Position(1)*CLvbeta*Svproj;
        sumCLvbS = sumCLvbS + CLvbeta*Svproj;
    end
        
end

EqTailX = sumXCLvbS / sumCLvbS - WeightData.CGfly(1,1);
EqTailY = sumYCLvbS / sumCLvbS - WeightData.CGfly(1,2);
beta = 8*1.6; % Requirement from Ilhan
eqTailForce = Meng/cosd(beta)/EqTailX;

Torque = eqTailForce*EqTailY;

SideForceData.VertTail.Force = eqTailForce;
SideForceData.VertTail.Position = EqTailX;
SideForceData.VertTail.Y = EqTailY;
SideForceData.VertTail.Torque = Torque;
SideForceData.VertTail.Type = 'Point';
SideForceData.Engine.Moment = -Meng;
SideForceData.Engine.Position = sumxT/sumT;
SideForceData.Engine.Type = 'Moment';

end

