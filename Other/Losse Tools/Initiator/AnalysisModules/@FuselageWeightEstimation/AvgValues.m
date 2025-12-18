function v = AvgValues(arr)
    s = size(arr);
    if s(2) > 1 && s(1) > 1
        v = (arr(1:end-1,:)+arr(2:end,:))/2;
    else
        v = (arr(1:end-1)+arr(2:end))/2;
    end
end