function positionControlSurfaces(obj)
%POSITIONCONTROLSURFACE Positions all control surfaces

% Get reference lengths
[xRef,~,zRef] = obj.getReferenceDimensions;

% Position canard
CanardPart = obj.Aircraft.findPart('Canard');
if ~isempty(CanardPart)
    switch obj.Aircraft.Type
        case 'Canard'
            xFraction = obj.Controller.getSetting('CanardCanardXPosition');
            zFraction = obj.Controller.getSetting('CanardCanardZPosition');
        case 'ThreeSurface'
            xFraction = obj.Controller.getSetting('TSACanardXPosition');
            zFraction = obj.Controller.getSetting('TSACanardZPosition');
    end
    if isnan(xFraction)
        error('CanardXPosition not set in settings.xml');
    end
    if isnan(zFraction)
        error('CanardZPosition not set in settings.xml');
    end
    
    % Get wing location, default to low-wing
    if isfield(obj.Aircraft.ConfigurationParameters,'WingLocation')
        mainWingLocation = obj.Aircraft.ConfigurationParameters.WingLocation;
    else
        mainWingLocation = 'low';
    end
    
    % position canard on other side of fuselage than the main wing to avoid
    % wake interference
    
    if strcmpi(mainWingLocation,'high')
        zFraction = -zFraction;
    end
    
    CanardPart.Position(1) = xFraction * xRef;
    CanardPart.Position(2) = 0;
    CanardPart.Position(3) = zFraction * zRef/2;
end

obj.positionVerticalTail(obj);
obj.positionHorizontalTail(obj);
obj.positionDorsalFin(obj);

end

