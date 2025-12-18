function addCabin(obj,P)
%ADDCABIN adds cabin to the fuselage object
% Method of the Fuselage class

% Check if added part is indeed a part and add it to the .Parts structure
% of the Fuselage object
if le(metaclass(P),metaclass(P('')))
    if ~isempty(P.Name)
        % remove spaces from name
        obj.Cabins{end+1} = P;
    else
        error('Part has no name');
    end
else
    error('Added object is no Part');
end

end

% MODIFIED VERSION OF ADDPART OF AIRCRAFT CLASS
