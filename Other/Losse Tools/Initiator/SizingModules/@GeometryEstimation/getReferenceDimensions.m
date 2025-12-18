function [xRef,yRef,zRef,posRef] = getReferenceDimensions(obj)
%GETREFERENCEDIMENSIONS Get dimensions of main part used in the
%GeometryEstimation methods

% Get MainPart object
MainPart = obj.Aircraft.Parts.(removeSpaces(obj.Aircraft.MainPart));
if isa(MainPart,'Fuselage')
    xRef = MainPart.Length;
    yRef = MainPart.Diameter/2;
    zRef = MainPart.Height;
    posRef = MainPart.Position;
elseif isa(MainPart,'Wing')
    xRef = MainPart.RootChord;
    yRef = MainPart.Span/2;
    zRef = xRef*MainPart.TcRatios(1);
end

end

