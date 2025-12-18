function [m] = ft2m(ft,dim)
%FT2M Feet to meters

if nargin == 1;
    dim = 1;
end

m = 0.3048^dim * ft;

end