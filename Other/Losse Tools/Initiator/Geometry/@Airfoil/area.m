function S = area(obj)
%AREA Calculates the section area

[X,Y,Z] = obj.getGeometry;
[U,~,V] = Geometry.rotate(X,Y,Z,-obj.Orientation);

S = polyarea(U,V);

end

