function [ft] = in2ft(in,dim)
%in2ft Inches to feet

if nargin == 1;
    dim = 1;
end

ft = (1/12)^dim * in;

end