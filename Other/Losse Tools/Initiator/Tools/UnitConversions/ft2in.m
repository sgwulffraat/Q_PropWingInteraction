function [in] = ft2in(ft,dim)
%ft2in Feet to inches

if nargin == 1;
    dim = 1;
end

in = 12^dim * ft;

end