function result = getParameterInStruct(resultStruct, path)

nextField = path{1};
path = path(2:end);
result = reshape([resultStruct.(nextField)], size(resultStruct));

if isstruct(result) && ~isempty(path)
    result = AVLAero.getParameterInStruct(result, path);
end

end