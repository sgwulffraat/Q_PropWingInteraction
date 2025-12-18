function area = calculateArea(X,Y,Z)

dim = size(X);

area = 0;

for i = 1:dim(1)-1
    for j = 1:dim(2)-1
        A = [X(i,j); Y(i,j); Z(i,j)];
        B = [X(i,j+1); Y(i,j+1); Z(i,j+1)];
        C = [X(i+1,j+1); Y(i+1,j+1); Z(i+1,j+1)];
        D = [X(i+1,j); Y(i+1,j); Z(i+1,j)];
        
        K = 0.5*(abs(cross(C-A,D-B)));
        
        area = area + norm(K);
    end
end

end