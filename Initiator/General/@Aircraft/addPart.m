function addPart(obj,P)
%ADDPART adds part to the aircraft object
% Method of the Aircraft class

% Check if added part is indeed a part and add it to the .Parts structure
% of the Aircraft object
if le(metaclass(P),metaclass(P('')))
    if ~isempty(P.Name)
        % remove spaces from name
        obj.Parts.(removeSpaces(P.Name)) = P;
    else
        error('Part has no name');
    end
else
    error('Added object is no Part');
end

end

