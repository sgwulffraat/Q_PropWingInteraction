% --------------------------------------------------------------------
% function gaussElim(A,b)
% purpose: performs Gaussian Elimination with backsubstitution
% inputs:  A (square NxN matrix)
%          b (Nx1 vector)
% outputs: x (solution to Ax = b)
% author:  Erwin Kok
% --------------------------------------------------------------------
function [x] = gaussElim(A,b)

N = max(size(A));

% Perform Gaussian Elimination
for j=2:N
    for i=j:N
        m = A(i,j-1)/A(j-1,j-1);
        A(i,:) = A(i,:) - A(j-1,:)*m;
        b(i) = b(i) - m*b(j-1);
    end
end

% Perform back substitution
x = zeros(N,1);
x(N) = b(N)/A(N,N);

for j=N-1:-1:1
    x(j) = (b(j)-A(j,j+1:N)*x(j+1:N))/A(j,j);
end

return