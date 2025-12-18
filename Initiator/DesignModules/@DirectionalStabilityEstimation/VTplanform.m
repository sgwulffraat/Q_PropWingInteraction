function Tail = VTplanform(X,Inputs)
% Turns the design vector into a planform. 
% Design vector is in real, metric units.

Tail.Span = X(1);
Tail.Area = X(2);
Tail.SweepsLE = X(3);
Tail.Tapers = X(4);
Tail.Position = Inputs.Position; % Trailing edge of root! Stays constant over optimization.

Tail.AR = Tail.Span^2/Tail.Area;
Tail.RootChord = 2*Tail.Span/(Tail.AR*(1+Tail.Tapers));
Tail.TipChord = Tail.RootChord*Tail.Tapers;
Tail.SweepsQC = atand( tand(Tail.SweepsLE) - 0.25 * 2*Tail.RootChord/ Tail.Span * (1-Tail.Tapers) );
Tail.SweepsSC = atand( tand(Tail.SweepsLE) - 0.50 * 2*Tail.RootChord/ Tail.Span * (1-Tail.Tapers) );

% Outline, used for conversions between Initiator and Obert planform
% [X,Z] on rows, columns are [LE root; TE root; TE tip; LE tip, LE root]
% First, define outline with respect to LE of root
Tail.Outline = [0, 0; ...
                Tail.RootChord, 0; ...
                Tail.Span.*tand(Tail.SweepsLE)+Tail.TipChord, Tail.Span;...
                Tail.Span.*[tand(Tail.SweepsLE), 1]; ...
                0, 0];
% Second, add global coordinate of LE of root
Tail.Outline(:,1) = Tail.Outline(:,1) + Tail.Position(1) - Tail.RootChord;
Tail.Outline(:,2) = Tail.Outline(:,2) + Tail.Position(3);

% Mean aerodynamic chord
Tail.MAC = (2/3)*Tail.RootChord*((1+Tail.Tapers+Tail.Tapers^2)/(1+Tail.Tapers));
zMAC = (Tail.Span/3)*((1+2*Tail.Tapers)/(1+Tail.Tapers));
Tail.MAC_position = [Tail.Position(1)+zMAC*tand(Tail.SweepsLE)-Tail.RootChord, Tail.Position(2), Tail.Position(3)+zMAC];
Tail.MAC_QCposition = [Tail.MAC_position(1)+Tail.MAC/4, Tail.MAC_position(2), Tail.MAC_position(3)];

end