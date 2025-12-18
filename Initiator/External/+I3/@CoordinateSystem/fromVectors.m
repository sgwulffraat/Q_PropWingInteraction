function cs = fromVectors(location, firstVector, secondVector, varargin)

normal = cross(firstVector,secondVector);
rotation = createRotationVector3d([0 0 1],normal);
translation = createTranslation3d(location);
transform = composeTransforms3d(rotation,translation);
cs = I3.CoordinateSystem(varargin{:}, 'BasisTransform', transform);

end
