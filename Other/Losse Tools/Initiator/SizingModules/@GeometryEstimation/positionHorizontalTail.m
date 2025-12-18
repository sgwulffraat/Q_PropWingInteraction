function positionHorizontalTail(obj)
%POSITIONHORIZONTALTAIL Positions horizontal tail

FusePart = obj.Aircraft.findPart('Fuselage');

% Position horizontal tail plane
HTailPart = obj.Aircraft.findPart('HorizontalTail');
if ~isempty(HTailPart)
    if isfield(obj.Aircraft.ConfigurationParameters,'TailType')
        tailType = lower(obj.Aircraft.ConfigurationParameters.TailType);
    else
        tailType = 'standard';
    end
    
    VTailPart = obj.Aircraft.findPart('VerticalTail',true);
    VTailPart = VTailPart{end};
    
    if strcmp(tailType,'ttail')
        % Place on top of the vertical tail
        HTailPart.Location = VTailPart.Name;
        HTailPart.Position = VTailPart.getPosOnLeadingEdge(1);
    elseif strcmp(tailType,'cruciform')
        % placement along vertical tail
        HTailVTailFraction = obj.Controller.getSetting('HTailVTailFraction');
        if isnan(HTailVTailFraction)
            error('HTailVTailFraction not set in settings.xml!');
        end
        HTailPart.Location = VTailPart.Name;
        VTailTip = VTailPart.getPosOnLeadingEdge(1);
        VTailRoot = VTailPart.getPosOnLeadingEdge(0);
        HTailPart.Position = VTailRoot + (VTailTip-VTailRoot) * HTailVTailFraction;

    else
        % placement routine similar to vertical tail
        trailingEdgeOffset = obj.Controller.getSetting('HTTrailingEdgeOffset');
        if isnan(trailingEdgeOffset)
            error('HTTrailingEdgeOffset not set in settings.xml!');
        end
        xFraction = 1 - (HTailPart.RootChord / FusePart.Length) - trailingEdgeOffset;
        HTailPart.Position(1) = xFraction * FusePart.Length;
        HTailPart.Position(2) = 0;
        HTailPart.Position(3) = VTailPart.Position(3);
    end
end

end


