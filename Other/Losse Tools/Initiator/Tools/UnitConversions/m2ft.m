function [ft] = m2ft(m,dim)
%M2FT Meters to feet

if nargin == 1;
    dim = 1;
end

ft = 0.3048^-dim * m;

end