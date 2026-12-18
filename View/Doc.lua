local Doc = {}

function Doc.New(eyebrow, title)
    return {
        { Kind = "Eyebrow", Text = eyebrow },
        { Kind = "Title", Text = title },
        { Kind = "Separator" }
    }
end

function Doc.Row(doc, key, value, tone)
    if value == nil or value == "" then return end
    table.insert(doc, { Kind = "Row", Label = L(key), Value = tostring(value), Tone = tone })
end

function Doc.Rows(prefix)
    return function(doc, key, value, tone)
        if value == nil or value == "" then return end
        table.insert(doc, { Kind = "Row", Label = L(prefix .. key), Value = tostring(value), Tone = tone })
    end
end

function Doc.Text(doc, text, tone)
    table.insert(doc, { Kind = "Text", Text = text, Tone = tone })
end

return Doc
