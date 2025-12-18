% --------------------------------------------------------------------
% function randint(a,b,N,M)
% purpose:  creates a random integer array (NxM) on the interval [a,b]
%           
% inputs:   a (lower bound interval)
%           b (upper bound interval)
%           N (optional - defines size A)
%           M (optional - defines size A)
% outputs:  A (NxM array of random integers)
%             (1x1 if N and M are not specified)
% author:  Erwin Kok
% --------------------------------------------------------------------


function [A] = randint(a,b,N,M)

%rand('twister', sum(100*clock));
if nargin > 2
    A = ceil(a-1+(b-a+1).*rand(N,M));
else
    A = ceil(a-1+(b-a+1).*rand(1,1));
end
end