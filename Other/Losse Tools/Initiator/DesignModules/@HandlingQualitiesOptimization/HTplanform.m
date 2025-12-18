function HT = HTplanform(X,obj,LQR,CCD)
% This function creates a blueprint of the tail, to later access the values
Tail = obj.Aircraft.findPart('HorizontalTail');
%% Design Variables (Geometry)
HT.AR = X(1);
HT.Area = X(2);
HT.SweepsLE = X(3);
HT.Span = sqrt(HT.AR*HT.Area);
% Wing Position, included in the HT structure because it's used
HT.Wing.Apex = X(4);
HT.Taper = X(5);
 %% Derived Parameters
HT.RootChord = (2*HT.Span)/(HT.AR*(1+HT.Taper));
HT.TipChord = HT.RootChord*HT.Taper;
HT.SweepsQC = atand( tand(HT.SweepsLE) - 0.25 * 2*HT.RootChord/ HT.Span * (1-HT.Taper) );
HT.SweepsSC = atand( tand(HT.SweepsLE) - 0.50 * 2*HT.RootChord/ HT.Span * (1-HT.Taper) );
%% Define Leading edge and trailing edge position of the HT
HT.Position = Tail.Position;   %Positions defined in the actual tail
HT.TEPosition = HT.Position(1)+Tail.RootChord;   %It is fixed
HT.LEPosition = HT.TEPosition - HT.RootChord;    %It varies with the root chord
%% Updated mean aerodynamic chord
HT.MAC = (2/3)*HT.RootChord*((1+HT.Taper+HT.Taper^2)/(1+HT.Taper));
yMAC = (HT.Span/6)*((1+2*HT.Taper)/(1+HT.Taper));
HT.MAC_position = [HT.LEPosition+(yMAC*tand(HT.SweepsLE)), yMAC, HT.Position(3)+(yMAC*tand(Tail.Dihedrals))];
HT.MAC_QCposition = [HT.MAC_position(1)+HT.MAC/4, HT.MAC_position(2), HT.MAC_position(3)];
%% Determine the planform for plotting
HT.Outline = [HT.LEPosition, 0; ...
              HT.LEPosition + HT.Span/2.*tand(HT.SweepsLE), HT.Span/2;...
              HT.LEPosition + HT.Span/2.*tand(HT.SweepsLE)+HT.TipChord, HT.Span/2;...
              HT.TEPosition, 0;...
              HT.LEPosition, 0];
HT.OutlineLeft = [HT.LEPosition, 0; ...
              HT.LEPosition + HT.Span/2.*tand(HT.SweepsLE), -HT.Span/2;...
              HT.LEPosition + HT.Span/2.*tand(HT.SweepsLE)+HT.TipChord, -HT.Span/2;...
              HT.TEPosition, 0;...
              HT.LEPosition, 0];
end

