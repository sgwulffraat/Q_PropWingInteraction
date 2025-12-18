function cs = fromNormal(location, normal, varargin)
plane = createPlane(location(:)', normal(:)');
transform = createBasisTransform3d(CoordinateSystem.ReferencePlane, plane);
cs = CoordinateSystem(varargin{:},'BasisTransform',transform);
end
