function writePlacement(obj,h,xpath,name,varargin)
%WRITEPLACEMENT Writes placement structure to CPACS XML
% Usage:
% writePlacement(h,xpath,name,part)
% writePlacement(h,xpath,name,orientation,position,scaling)

if length(varargin) < 3
    part = varargin{1};
    if length(varargin) == 1
        refPart = obj.Aircraft.Parts.(removeSpaces(part.Location));
    else
        refPart = varargin{2};
    end
    orientation = part.Orientation;
    position = part.Position;
    scaling = ones(1,3);
elseif length(varargin) == 3
    orientation = varargin{1};
    position = varargin{2};
    scaling = varargin{3};
else
    error('Invalid function call!');
end

tixiCreateElement(h,xpath,name);
xpath = [xpath '/' name];
CPACSWriter.writeXYZVector(h,xpath,'scaling',scaling(1),scaling(2),scaling(3));
CPACSWriter.writeXYZVector(h,xpath,'rotation',orientation(1),orientation(2),orientation(3));
CPACSWriter.writeXYZVector(h,xpath,'translation',position(1),position(2),position(3));
tixiAddTextAttribute(h,[xpath '/translation'],'refType','absGlobal');

end

