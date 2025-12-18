function [Windows] = getWindows(obj,Cabin,Sections,FrameSpacing)
% This functions estimated the number of windows on the fuselage.

WindowSpacing = FrameSpacing; % Trivial, but it indicates the assumption

% The line along which a window can be positioned
WindowsXY = [Cabin.x', Cabin.w'];
% WindowsXY = [Sections.x0', Sections.w'];

% If a wing is connected to the cabin at the middle, do not count it as a
% parts where windows can be placed. When no wing is attached this is
% ignored
if strcmpi(obj.Aircraft.ConfigurationParameters.WingLocation,'Middle')
    MainWings = obj.Aircraft.findPart('MainWing',true);
    XRoot = MainWings{1}.outerPoints;
    XRoot = XRoot(:,1);
    WindowsXYFront = WindowsXY(Sections.x0<XRoot(1),:);
    WindowsXYRear = WindowsXY(Sections.x0>XRoot(2),:);
    
    NWindowsFront = 2*floor(sum(sqrt(sum(diff(WindowsXYFront,1,1).^2,2)),1)/WindowSpacing);
    NWindowsRear = 2*floor(sum(sqrt(sum(diff(WindowsXYRear,1,1).^2,2)),1)/WindowSpacing);
    
    Windows = NWindowsFront + NWindowsRear;
else
    Windows = 2*floor(sum(sqrt(sum(diff(WindowsXY,1,1).^2,2)),1)/WindowSpacing);
end

end