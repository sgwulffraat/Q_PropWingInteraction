function CGx = calcCG(X,Y)
%CALCG Calculate the CG from 2D data
    if nargin==1
        Y = X(:,2);
        X = X(:,1);
    end
    
    % If row vector, make col vector
    X = reshape(X,max(size(X)),1);
    Y = reshape(Y,max(size(Y)),1);
    
    A = unique([X Y],'rows');
    
    X = A(:,1);
    Y = A(:,2);

    MidpointX = (X(1:end-1) + X(2:end))/2;

    TriangularMoment = (X(1:end-1)+2/3*diff(X))*1/2.*diff(Y).*diff(X);
    RectangularMoment = Y(1:end-1).*diff(X).*MidpointX;    
    
    CGx = sum(RectangularMoment+TriangularMoment)/trapz(X,Y);
end