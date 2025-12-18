function Htot = HTot(obj,AoA,FlapDeflection)

%% Determine vertical distance between propeller slipstream centreline and horizontal tailplane
%Vertical distance is composed of 4 different factors HT, DeltaHl, DeltaHe, DeltaHslip:

%Ht = The geometrical distance between the tail surface and propeller axis at alpha = 0
Ht = obj.AircraftData.HorizontalTailZ - obj.AircraftData.PropellerZ;

%DeltaHl = Vertical displacement of the horizontal tail due to angle of attack
% Determine quarter-chord distances
Tail = obj.Aircraft.findPart('HorizontalTail');
[TailMAC,TailMACX,TailMACY,TailMACZ] = Tail.meanAeroChord;
Wing = obj.Aircraft.findPart('MainWing');
[WingMAC,WingLEMAC] = Wing.meanAeroChord;

lh = (TailMACX(1)+TailMAC*0.25) - (WingLEMAC(1)+WingMAC*0.25);
DeltaHl = -lh * sind(AoA);

%DeltaHe = The vertical displacement of the slipstream centre line passing through the clean wing's trailing edge

TrailingLoc = Wing.getPosOnTrailingEdge(TailMACY(1)/Wing.Span*2);   %Wing trailing edge location corresponding with tailplane MAC
lhstar = TailMACX(1)+TailMAC*0.25 - TrailingLoc(1);

% Determine downwash factor Ke
Slipstream_Chord = Wing.getPosOnTrailingEdge(obj.AircraftData.PropellerY/Wing.Span*2) - Wing.getPosOnLeadingEdge(obj.AircraftData.PropellerY/Wing.Span*2);

% Digitalize Ke graph - Figure 32 in Obert.
X = [1 2 3 4 5];
Y = [2.00 1.70 1.53 1.40 1.31];
Ke = interp1(X,Y,lh/Slipstream_Chord(1),'spline');

DeltaHe = lhstar * tand(Ke*obj.Aero.deh_CL*obj.Aero.dCL_dAlpha*AoA(i) + Ke*obj.Aero.deh_CL*obj.Aero.Delta_CL_Slipstream + Ke*Downwash_AlphaZero);

%DeltaHslip = The vertical displacement of the slipstream is composed of three terms: DeltaHt_alpha, DeltaHt_flap, DeltaHt_flapUp
%DeltaHt_alpha = The (upward) vertical displacement of the propeller disc centre due to angle-of-attack
DeltaHt_alpha = -((WingLEMAC(1)-WingMAC*0.25) - obj.AircraftData.PropellerX)*sind(AoA(i));

%DeltaHt_flap = The (downward) vertical displacement of the wing trailing-edge when the flaps are deflected
DeltaHt_flap = FlapChord * sind(FlapDeflection); 

%DeltaHt_flapUp = the (upward) vertical displacement due to flap deflection of the streamline running through the propeller disc centre between the propeller and the quarterchord point on the airfoil

DeltaHt_flapUp = 0.25*((WingLEMAC(1)-WingMAC*0.25)-obj.AircraftData.PropellerX)*sin(FlapDeflection); 

DeltaHslip = DeltaHt_alpha + DeltaHt_flap + DeltaHt_flapUp;

Htot = Ht + DeltaHl + DeltaHe + DeltaHslip;