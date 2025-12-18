function [eqWing] = equivalentWing(obj, ~)

[x,y,z] = obj.outerPoints;

area = Geometry.calculateArea(x,y,z);

dsLe = sqrt(diff(x(1,:)).^2 + diff(y(1,:)).^2 + diff(z(1,:)).^2);
span = sum(dsLe);

aspectRatio = span^2/area;

ds = sqrt(diff(y(1,:)).^2 + diff(z(1,:)).^2);
sweepsLe = atan2(diff(x(1,:)), ds);
sweepLe = rad2deg(sum(sweepsLe.*ds)/sum(ds));

ds = sqrt(diff(y(2,:)).^2 + diff(z(2,:)).^2);
sweepsTe = atan2(diff(x(2,:)), ds);
sweepTe = rad2deg(sum(sweepsTe.*ds)/sum(ds));

sweep = @(pos) (pos * sweepTe) + (1-pos) * sweepLe;

ds = sqrt(diff(x(1,:)).^2 + diff(y(1,:)).^2);
dihedrals = atan2(diff(z(1,:)), ds);
dihedral = rad2deg(sum(dihedrals.*ds)/sum(ds));

chords = diff(x);
taper = chords(end) / chords(1);

[mac, xMac, yMac, zMac] = obj.meanAeroChord;

eqWing.ApexPosition = [x(1,1) y(1,1) z(1,1)];
eqWing.AR = aspectRatio;
eqWing.Planform = area;
eqWing.MAC = mac;
eqWing.MACLEPosition = [xMac(1) yMac(1) zMac(1)];
eqWing.MACTEPosition = [xMac(2) yMac(2) zMac(2)];
eqWing.Taper = taper;
eqWing.RootChord = chords(1);
eqWing.TipChord = chords(end);
eqWing.SweepLE = sweepLe;
eqWing.Sweep = sweep;
eqWing.Dihedral = dihedral;
eqWing.Twist = obj.Twists(end)-obj.Twists(1);
eqWing.RootTC = obj.TcRatios(1);
eqWing.TipTC = obj.TcRatios(end);

end