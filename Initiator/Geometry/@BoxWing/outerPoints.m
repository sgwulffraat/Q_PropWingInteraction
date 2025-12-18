function [X,Y,Z] = outerPoints(obj)
%OUTERPOINTS Gets outerpoints of the BoxWing object

obj.getGeometry;

[XF,YF,ZF] = obj.FrontWing.outerPoints;
[XR,YR,ZR] = obj.RearWing.outerPoints;
[XC,YC,ZC] = obj.Connector.outerPoints;

X = [XF XC XR fliplr(-XC)];
Y = [YF YC YR fliplr(-YC)];
Z = [ZF ZC ZR fliplr(-ZC)];

end

