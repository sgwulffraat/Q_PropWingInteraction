function PlotHorizontalStabilityResults(obj, AircraftData, HTresults, Intersections, Planform, HTresNew)
%% Function Results
% This funciton is used to plot the locations of the neutral point along
% the x-axis of the aircraft.

% Nick van den Dungen (2016)

%% Input

NwingPos    = length(HTresults.MainWingFuselageX);
MAC         = AircraftData.MAC;

%% Plot
% fig_HorStabRes = obj.Controller.getFigure(90);
% set(fig_HorStabRes,'Name','Horizontal Stability Plot');
% clf
% for i = 1:NwingPos
%     subplot(NwingPos,1,i)
%     hold on
%         % CG Locations
%         plot(HTresults.OEM_XCG_LEMAC(i),0,'kx', 'MarkerSize', 15, 'DisplayName', 'X_{CG} OEM');   
%         plot((HTresults.CGminX(i)-HTresults.LEMAC(i))/AircraftData.MAC,0,'bo', 'MarkerSize', 15, 'DisplayName', 'X_{CG} Forward');   
%         plot((HTresults.CGmaxX(i)-HTresults.LEMAC(i))/AircraftData.MAC,0,'ro', 'MarkerSize', 15, 'DisplayName', 'X_{CG} Aft');   
%         % Neutral Point Locations
%         plot(HTresults.ControlStall(i),0,'b.', 'MarkerSize', 20, 'DisplayName', 'Control at stall')
%         plot(HTresults.ControlTakeoffRotation(i),0,'g.', 'MarkerSize', 20, 'DisplayName', 'Control at takeoff')
%         plot(HTresults.StickFixedNPSM(i),0,'r.', 'MarkerSize', 20, 'DisplayName', 'Neutral stability with margin')
%         plot(HTresults.StickFixedNP(i), 0,'c.', 'MarkerSize', 20, 'DisplayName', 'Neutral stability')
%         legend(gca,'show','Location','EastOutside');
%         xlabel('x from LEMAC [x/MAC]');
%         title(strcat(['MainWingFuselageX = ',num2str(HTresults.MainWingFuselageX(i))]));
% end

fig_HorStabRes2 = obj.Controller.getFigure(83);
set(fig_HorStabRes2,'Name','HorizontalStabilityPlot');
clf
hold on
grid on
% Plot Intersections
PlotIntersections = false;
% Design Space
DesignSpace.Upper.Wing = ones(1,2)*Intersections.ControlStall.Wing;
DesignSpace.Upper.X = [Intersections.ControlStall.X interp1(HTresults.MainWingFuselageX, HTresults.CGmax, Intersections.ControlStall.Wing)];
if strcmp(HTresNew.ActiveConstraint, 'StickFixedNP')
    DesignSpace.Lower.Wing = ones(1,2)*Intersections.StickFixedNP.Wing;
    DesignSpace.Lower.X = [Intersections.StickFixedNP.X interp1(HTresults.MainWingFuselageX, HTresults.CGmin, Intersections.StickFixedNP.Wing)];
else
    DesignSpace.Lower.Wing = ones(1,2)*Intersections.StickFixedNPSM.Wing;
    DesignSpace.Lower.X = [Intersections.StickFixedNPSM.X interp1(HTresults.MainWingFuselageX, HTresults.CGmin, Intersections.StickFixedNPSM.Wing)];
end
fill([DesignSpace.Upper.X DesignSpace.Lower.X], [DesignSpace.Upper.Wing DesignSpace.Lower.Wing], 'g', 'DisplayName', 'Feasible Wing Positions')
% CG lines
h(1) = plot(HTresults.OEM_XCG_LEMAC,HTresults.MainWingFuselageX,'k--x', 'MarkerSize', 5, 'DisplayName', 'OEM CG location');   
h(2) = plot(HTresults.CGmin,HTresults.MainWingFuselageX,'b--o', 'MarkerSize', 5, 'DisplayName', 'Forward CG location');   
h(3) = plot(HTresults.CGmax,HTresults.MainWingFuselageX,'r-.o', 'MarkerSize', 5, 'DisplayName', 'Aft CG location ');   
% Controllability Lines
h(4) = plot(HTresults.ControlStall,HTresults.MainWingFuselageX,'b^-', 'MarkerSize', 5, 'DisplayName', 'Control at stall');
h(5) = plot(HTresults.ControlTakeoffRotation,HTresults.MainWingFuselageX,'gv-', 'MarkerSize', 5, 'DisplayName', 'Control at takeoff');
% h(16) = plot(HTresults.ControlTakeoffRotationOEI,HTresults.MainWingFuselageX,'g^--', 'MarkerSize', 10, 'DisplayName', 'Control at takeoff OEI');
% Stability Lines
h(6) = plot(HTresults.StickFixedNPSM,HTresults.MainWingFuselageX,'r.-.', 'MarkerSize', 5, 'DisplayName', strcat(['Neutral stability with margin = ', num2str(HTresNew.StaticMarginNew)]));
h(7) = plot(HTresults.StickFixedNP, HTresults.MainWingFuselageX,'c.-', 'MarkerSize', 5, 'DisplayName', 'Neutral stability');
% Intersections
if ~isempty(Intersections) && PlotIntersections
    Xmin = min([Intersections.StickFixedNPSM.X Intersections.StickFixedNP.X Intersections.ControlStall.X Intersections.ControlTakeoffRotation.X]);
    Xmax = max([Intersections.StickFixedNPSM.X Intersections.StickFixedNP.X Intersections.ControlStall.X Intersections.ControlTakeoffRotation.X]);
    % Intersecting points
    h(8) = plot(Intersections.StickFixedNPSM.X, Intersections.StickFixedNPSM.Wing, 'k*');
    h(9) = plot(Intersections.StickFixedNP.X, Intersections.StickFixedNP.Wing, 'k*');
    h(10) = plot(Intersections.ControlStall.X, Intersections.ControlStall.Wing, 'k*');
    h(11) = plot(Intersections.ControlTakeoffRotation.X, Intersections.ControlTakeoffRotation.Wing, 'k*');
    % Intersecting lines
    h(12) = plot([Xmin Xmax], [Intersections.StickFixedNPSM.Wing Intersections.StickFixedNPSM.Wing], 'k-.');
    h(13) = plot([Xmin Xmax], [Intersections.StickFixedNP.Wing Intersections.StickFixedNP.Wing], 'k-.');
    h(14) = plot([Xmin Xmax], [Intersections.ControlStall.Wing Intersections.ControlStall.Wing], 'k-.');
    h(15) = plot([Xmin Xmax], [Intersections.ControlTakeoffRotation.Wing Intersections.ControlTakeoffRotation.Wing], 'k-.');
end
Xmin = min([HTresults.OEM_XCG_LEMAC HTresults.CGmin HTresults.CGmax HTresults.ControlStall HTresults.StickFixedNPSM HTresults.StickFixedNP]); % HTresults.ControlTakeoffRotation
Xmax = max([HTresults.OEM_XCG_LEMAC HTresults.CGmin HTresults.CGmax HTresults.ControlStall HTresults.StickFixedNPSM HTresults.StickFixedNP]); % HTresults.ControlTakeoffRotation
% Design Point 
plot([Xmin Xmax], ones(1,2)*Planform.WingApexOpt/AircraftData.FuselageLength, 'k-', 'DisplayName', strcat(['Ideal wing location = ', num2str(round(Planform.WingApexOpt/AircraftData.FuselageLength,3))]));
switch HTresNew.ActiveConstraint.LimitCase
    case 'StickFixedNP'
        plot(Intersections.StickFixedNP.X, Intersections.StickFixedNP.Wing, 'r*', 'DisplayName', 'Design Point');
    case 'StickFixedNPSM'
        plot(Intersections.StickFixedNPSM.X, Intersections.StickFixedNPSM.Wing, 'r*', 'DisplayName', 'Design Point');
    case 'ControlStall'
        plot(Intersections.ControlStall.X, Intersections.ControlStall.Wing, 'r*', 'DisplayName', 'Design Point');
    case 'ControlTakeoffRotation'
        plot(Intersections.ControlTakeoffRotation.X, Intersections.ControlTakeoffRotation.Wing, 'r*', 'DisplayName', 'Design Point');
end
xlim([Xmin Xmax]);
legend(gca,'show','Location','EastOutside');
xlabel('x_{cg} from LEMAC [x/MAC]');
ylabel('X_{WingApex}/L_{fuselage} [-]');
end


