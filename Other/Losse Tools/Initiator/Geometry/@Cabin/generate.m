function generate(obj)
%GENERATE Generates the Cabin
    
    obj.X = repmat(obj.x',1,2);
    obj.Y = 0.5*[obj.FloorWidth; -obj.FloorWidth]';
    obj.Z = zeros(length(obj.x),2);

    generate@Geometry(obj);
end
