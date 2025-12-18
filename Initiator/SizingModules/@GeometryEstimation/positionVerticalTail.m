function positionVerticalTail(obj)
%POSITIONVERTICALTAIL Positions vertical tail surface(s)

% Get reference lengths
Fuselage = obj.Aircraft.findPart('Fuselage');

% Position vertical tail plane
VTailParts = obj.Aircraft.findPart('VerticalTail',true);
if ~isempty(VTailParts)
    N = length(VTailParts);
    
    % get tail-type, default to standard tail
    if isfield(obj.Aircraft.ConfigurationParameters,'TailType')
        tailType = lower(obj.Aircraft.ConfigurationParameters.TailType);
    else
        tailType = 'standard';
    end
    
    % Offset from rear of fuselage
    trailingEdgeOffset = obj.Controller.getSetting('VTTrailingEdgeOffset');
    if isnan(trailingEdgeOffset)
        error('VTTrailingEdgeOffset not set in settings.xml!');
    end
    
    for n = 1:N
        if strcmpi(tailType,'vtail')
            tailAngle = obj.Controller.getSetting('VTailAngle');
            if isnan(tailAngle)
                error('VTailAngle not set in settings.xml!');
            end
            if mod(n,2) == 0
                VTailParts{n}.Orientation = [tailAngle 0 0];
            else
                VTailParts{n}.Orientation = [180-tailAngle 0 0];
            end
        else
            VTailParts{n}.Orientation = [90 0 0];
        end
        
        if N == 1
            % One middle fin
            yFraction = 0;
        else
            yFrac = obj.Controller.getSetting('VTYPosition');
            if isnan(yFrac)
                error('VTYPosition not set in settings.xml!');
            end
            % Place to the sides and third tail in the middle
            if N >= 2
                yFraction = (2*n - 3) * yFrac;
                if n == 3
                    yFraction = 0;
                end
            end
        end
        
        % xFraction is LElocation/fuselageLength
        if strcmpi(obj.Aircraft.Type,'BlendedWingBody') || strcmpi(obj.Aircraft.Type,'OvalBlendedWingBody')
            temp = interp1(Fuselage.TEcurve(:,2),[Fuselage.TEcurve(:,1) Fuselage.TEcurve(:,3)],abs(yFraction) * Fuselage.Diameter/2,'spline');
            xTE = temp(1);
            xFraction = (xTE-VTailParts{n}.RootChord)/Fuselage.Length - trailingEdgeOffset;
        else
            xFraction = 1 - (VTailParts{n}.RootChord / Fuselage.Length) - trailingEdgeOffset;
        end
        
        VTailParts{n}.Position(1) = xFraction * Fuselage.Length;
        VTailParts{n}.Position(2) = yFraction * Fuselage.Diameter/2;

        zPositionFraction = obj.Controller.getSetting('VTZPosition');
        if ~isnan(zPositionFraction)
            VTailParts{n}.Position(3) = Fuselage.Diameter*zPositionFraction;
        else
            % Vertical tail Z position is set such that VTail TE is on Fuselage camber line
            % If this is modified, also modify the Directional Stability Estimation module!
            % (The DSE module converts the tail from one planform definition to another)
            Pts = Fuselage.CenterAirfoil;
            CamberLine = (Pts(:,3)+Pts(:,2))/2;
            VTailParts{n}.Position(3) = interp1(Pts(:,1),CamberLine,VTailParts{n}.Position(1)+VTailParts{n}.RootChord,'linear','extrap');
        end
    end
end

end
