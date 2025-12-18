function cs = fromEulerAngles(location, angles, sequence, varargin)
if nargin < 3
    sequence = 'ZYX';
end
dcm = angle2dcm(angles(1), angles(2), angles(3), sequence);
transform = [[dcm location(:)];[0 0 0 1]];
cs = CoordinateSystem(varargin{:}, 'BasisTransform',transform);
end
