function [m] = in2m(in,dim)
%in2m Inches to meter

if nargin == 1;
    dim = 1;
end

m = 0.0254^dim * in;

end