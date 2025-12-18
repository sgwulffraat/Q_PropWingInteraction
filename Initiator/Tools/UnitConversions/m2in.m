function [in] = m2in(m,dim)
%M2IN Meters to inches

if nargin == 1;
    dim = 1;
end

in = 0.0254^-dim * m;

end