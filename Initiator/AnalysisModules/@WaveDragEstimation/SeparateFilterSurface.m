function [Left,Right]=SeparateFilterSurface(CurrentPart)
[X,Y,Z] = CurrentPart.getGeometry;
% Separates left and right coordinates (varies according to class)
switch class(CurrentPart)
    case 'Wing'
        if ~strcmp(CurrentPart.Type,'VerticalTail')
            % valid for MainWing, HorizontalTail and Canard
            Right.X=X(1:end-1,1:end/2);
            Right.Y=Y(1:end-1,1:end/2);
            Right.Z=Z(1:end-1,1:end/2);
            
            Left.X=X(1:end-1,end/2+1:end);
            Left.Y=Y(1:end-1,end/2+1:end);
            Left.Z=Z(1:end-1,end/2+1:end);
            
            
            % check about winglets
        elseif strcmp(CurrentPart.Type,'VerticalTail') && CurrentPart.Position(2)==0
            % if vertical teil is in de middle separates vertical tail and
            % calculates points in Y=0
            TE.X=X(1,:);
            TE.Y=zeros(1,size(Y,2));
            TE.Z=Z(1,:);
            
            xq=zeros(1,size(Y,2));
            LE.X=arrayfun(@(i) interp1(Y((end-1)/2-1:(end-1)/2+2,i),X((end-1)/2-1:(end-1)/2+2,i),xq(i),'spline',NaN),1:length(xq));
            LE.Y=zeros(1,size(Y,2));
            LE.Z=arrayfun(@(i) interp1(Y((end-1)/2-1:(end-1)/2+2,i),Z((end-1)/2-1:(end-1)/2+2,i),xq(i),'spline',NaN),1:length(xq));
            
            Right.X=cat(1,LE.X,X((end-1)/2+1:(end-1),:),TE.X);
            Right.Y=cat(1,LE.Y,Y((end-1)/2+1:(end-1),:),TE.Y);
            Right.Z=cat(1,LE.Z,Z((end-1)/2+1:(end-1),:),TE.Z);
            
            Left.X=cat(1,TE.X,X(1:(end-1)/2,:),LE.X);
            Left.Y=cat(1,TE.Y,Y(1:(end-1)/2,:),LE.Y);
            Left.Z=cat(1,TE.Z,Z(1:(end-1)/2,:),LE.Z);
        elseif strcmp(CurrentPart.Type,'VerticalTail') && CurrentPart.Position(2)>0
            Right.X=X;
            Right.Y=Y;
            Right.Z=Z;
            
            Left.X=[];
            Left.Y=[];
            Left.Z=[];
        elseif strcmp(CurrentPart.Type,'VerticalTail') && CurrentPart.Position(2)<0
            Right.X=[];
            Right.Y=[];
            Right.Z=[];
            
            Left.X=X;
            Left.Y=Y;
            Left.Z=Z;
        end
        
    case 'Fuselage'
        Right.X=X(1:end/2,:);
        Right.Y=Y(1:end/2,:);
        Right.Z=Z(1:end/2,:);
        
        Left.X=X(end/2+1:end,:);
        Left.Y=Y(end/2+1:end,:);
        Left.Z=Z(end/2+1:end,:);
    case 'Engine'
        if CurrentPart.Position(2)>0
            % External nacelle
            Right.X=permute(X(1:(end-1)/2,:),[2 1 3]);
            Right.Y=permute(Y(1:(end-1)/2,:),[2 1 3]);
            Right.Z=permute(Z(1:(end-1)/2,:),[2 1 3]);
            Left.X=[];
            Left.Y=[];
            Left.Z=[];
            
            % Internal nacelle
            Right.Xi=permute(X((end-1)/2+1:end-1,:),[2 1 3]);
            Right.Yi=permute(Y((end-1)/2+1:end-1,:),[2 1 3]);
            Right.Zi=permute(Z((end-1)/2+1:end-1,:),[2 1 3]);
            Left.Xi=[];
            Left.Yi=[];
            Left.Zi=[];
            
            % Creates XYZ inner engine
            Left.XYZi=cat(3,Left.Xi,Left.Yi,Left.Zi);
            Right.XYZi=cat(3,Right.Xi,Right.Yi,Right.Zi);
        elseif CurrentPart.Position(2)<0
            % External nacelle
            Right.X=[];
            Right.Y=[];
            Right.Z=[];
            
            Left.X=permute(X(1:(end-1)/2,:),[2 1 3]);
            Left.Y=permute(Y(1:(end-1)/2,:),[2 1 3]);
            Left.Z=permute(Z(1:(end-1)/2,:),[2 1 3]);
            
            % Internal nacelle
            Right.Xi=[];
            Right.Yi=[];
            Right.Zi=[];
            
            Left.Xi=permute(X((end-1)/2+1:end-1,:),[2 1 3]);
            Left.Yi=permute(Y((end-1)/2+1:end-1,:),[2 1 3]);
            Left.Zi=permute(Z((end-1)/2+1:end-1,:),[2 1 3]);
                                    
            % Creates XYZ inner engine
            Left.XYZi=cat(3,Left.Xi,Left.Yi,Left.Zi);
            Right.XYZi=cat(3,Right.Xi,Right.Yi,Right.Zi);
        elseif CurrentPart.Position(2)==0
            % External nacelle
            Left.X=permute(X(1:(end-1)/2,end/2+1:end),[2 1 3]);
            Left.Y=permute(Y(1:(end-1)/2,end/2+1:end),[2 1 3]);
            Left.Z=permute(Z(1:(end-1)/2,end/2+1:end),[2 1 3]);
            
            Right.X=permute(X(1:(end-1)/2,1:(end)/2),[2 1 3]);
            Right.Y=permute(Y(1:(end-1)/2,1:(end)/2),[2 1 3]);
            Right.Z=permute(Z(1:(end-1)/2,1:(end)/2),[2 1 3]);
            
            % Internal nacelle
            Left.Xi=permute(X((end-1)/2+1:end-1,end/2+1:end),[2 1 3]);
            Left.Yi=permute(Y((end-1)/2+1:end-1,end/2+1:end),[2 1 3]);
            Left.Zi=permute(Z((end-1)/2+1:end-1,end/2+1:end),[2 1 3]);
            
            Right.Xi=permute(X((end-1)/2+1:end-1,1:(end)/2),[2 1 3]);
            Right.Yi=permute(Y((end-1)/2+1:end-1,1:(end)/2),[2 1 3]);
            Right.Zi=permute(Z((end-1)/2+1:end-1,1:(end)/2),[2 1 3]);
            
            % Creates XYZ inner engine
            Left.XYZi=cat(3,Left.Xi,Left.Yi,Left.Zi);
            Right.XYZi=cat(3,Right.Xi,Right.Yi,Right.Zi);
        end
end

% Deletes repeated sections

Left.XYZ=cat(3,Left.X,Left.Y,Left.Z);

try
%     XYZ=arrayfun(@(i) unique(permute(Left.XYZ(i,:,:),[2 3 1]),'rows','stable'),1:size(Left.XYZ,1),'UniformOutput',false);
    XYZ=arrayfun(@(i) permute(Left.XYZ(i,:,:),[2 3 1]),1:size(Left.XYZ,1),'UniformOutput',false);
    Left.XYZ=cat(3,XYZ{:});
catch
    n=6;
    A=Left.XYZ;
    Left.XYZ=round(A.*10^n)./10^n;
    XYZ=arrayfun(@(i) unique((permute(Left.XYZ(i,:,:),[2 3 1])),'rows','stable'),1:size(Left.XYZ,1),'UniformOutput',false);
    Left.XYZ=cat(3,XYZ{:});
end
Left.XYZ=permute(Left.XYZ,[3 1 2]);
if ~isempty(Left.X)
    Left.X=Left.XYZ(:,:,1);
    Left.Y=Left.XYZ(:,:,2);
    Left.Z=Left.XYZ(:,:,3);
else
    Left.X=[];
    Left.Y=[];
    Left.Z=[];
end

Right.XYZ=cat(3,Right.X,Right.Y,Right.Z);
try
%     XYZ=arrayfun(@(i) unique(permute(Right.XYZ(i,:,:),[2 3 1]),'rows','stable'),1:size(Right.XYZ,1),'UniformOutput',false);
    XYZ=arrayfun(@(i) permute(Right.XYZ(i,:,:),[2 3 1]),1:size(Right.XYZ,1),'UniformOutput',false);
    Right.XYZ=cat(3,XYZ{:});
catch
    n=6;
    A=Right.XYZ;
    Right.XYZ=round(A.*10^n)./10^n;
    XYZ=arrayfun(@(i) unique((permute(Right.XYZ(i,:,:),[2 3 1])),'rows','stable'),1:size(Right.XYZ,1),'UniformOutput',false);
    Right.XYZ=cat(3,XYZ{:});
end

Right.XYZ=permute(Right.XYZ,[3 1 2]);
if ~isempty(Right.X)
    Right.X=Right.XYZ(:,:,1);
    Right.Y=Right.XYZ(:,:,2);
    Right.Z=Right.XYZ(:,:,3);
else
    Right.X=[];
    Right.Y=[];
    Right.Z=[];
end

Right.Name=CurrentPart.Name;
Left.Name=CurrentPart.Name;
end
