function Surface=CalculateIntersection(MainSurface,Surface,obj)
[MSurf.vertices,MSurf.faces]=obj.getfaces(MainSurface.X',MainSurface.Y',MainSurface.Z');
[Surf.vertices,Surf.faces]=obj.getfaces(Surface.X',Surface.Y',Surface.Z');

try
    [~, Surf_MSurfSurf] = obj.SurfaceIntersection(MSurf, Surf);
    
catch %exception
    obj.showMessage(strcat('Intersection not calculated between:', MainSurface.Name,'-', Surface.Name))
%     msgString = getReport(exception);
    Surf_MSurfSurf.vertices=[0 0 0];
    Surface.Flag=true;
    
end
MainSurface=permute(cat(3,MainSurface.X,MainSurface.Y,MainSurface.Z),[2 3 1]);
Surface.XYZ=permute(cat(3,Surface.X,Surface.Y,Surface.Z),[2 3 1]);
S=arrayfun(@(i) replace_inner_coordinates2(MainSurface,Surface.XYZ(:,:,i),Surf_MSurfSurf.vertices),1:size(Surface.XYZ,3),'UniformOutput',false);
S=permute(cat(3,S{:}),[3 1 2]);
Surface.X=S(:,:,1);
Surface.Y=S(:,:,2);
Surface.Z=S(:,:,3);
Surface.XYZ=cat(3,Surface.X,Surface.Y,Surface.Z);
end


function Section=replace_inner_coordinates2(MainSurface,Section,intersection)
% Finds internal and external points
inner=zeros(size(Section,1),1);
inner_ext=zeros(size(Section,1),1);
lb_array=cell(size(Section,1),size(Section,2));
ub_array=cell(size(Section,1),size(Section,2));
%ixb_array=cell(size(Section,1),1);
% iyb_array=cell(size(Section,1),1);
% izb_array=cell(size(Section,1),1);
%ixb=cell(size(Section,1),1);
% iyzb=cell(size(Section,1),1);

for i=1:size(Section,1)
    for j=1:size(Section,2)
        lb_array{i,j}=MainSurface(:,j,:)<=Section(i,j);
        ub_array{i,j}=MainSurface(:,j,:)>=Section(i,j);
    end
    innerx_i=and(any(any(any(lb_array{i,1}))),any(any(any(ub_array{i,1}))));
    innery_i=and(any(any(any(lb_array{i,2}))),any(any(any(ub_array{i,2}))));
    innerz_i=and(any(any(any(lb_array{i,3}))),any(any(any(ub_array{i,3}))));
    inner(i,1)=all([innerx_i,innery_i,innerz_i]);
    % Extends True values in the inner logical matrix by 1 field
    if i~=1
        if or(inner(i,1),inner(i-1,1))
            inner_ext(i-1,1)=true;
            inner_ext(i,1)=true;
        end
    end
end
if or(inner(1),inner(end))
    tolerance=0.05;
    if inner(1)
        disttol=arrayfun(@(i) pdist([intersection(i,:); Section(1,:)])+pdist([intersection(i,:); Section(2,:)])-pdist([Section(1,:); Section(2,:)]),1:size(intersection,1));
    elseif inner(end)
        disttol=arrayfun(@(i) pdist([intersection(i,:); Section(end,:)])+pdist([intersection(i,:); Section(end-1,:)])-pdist([Section(end,:); Section(end-1,:)]),1:size(intersection,1));
    end
    [minsdistol,imindisttol]=min(disttol);
    
    
    if minsdistol<=tolerance
        intersection_coordinates=intersection(imindisttol,:);
    else
        intersection_coordinates=[];
    end
else
    intersection_coordinates=[];
end

if ~isempty(intersection_coordinates)
for i=1:size(Section,1)
    Section(i,:)=intersection_coordinates(1,:)*inner(i)+Section(i,:)*~inner(i);
end
end
%
% I_section=cat(1,I_section,I_section(size(I_section,1),:));
% if size(I_section,1)-find(I_section)<=find(I_section)
%     n=find(I_section);
%     I_section(n:end)=true;
%     I_section(n)=false;
% else
%     I_section(1:find(I_section))=true;
% end
% Section=cell2mat(arrayfun(@(i) +~I_section(i).*Section(i,:)+I_section(i).*intersection_coordinates,1:1:size(I_section,1),'UniformOutput',false)');
end




