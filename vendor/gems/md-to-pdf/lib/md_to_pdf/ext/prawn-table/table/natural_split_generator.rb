# frozen_string_literal: true

class ColumnSplitWidthCalculator < Prawn::Table::ColumnWidthCalculator
  def natural_split_widths
    @cells.each do |cell|
      unless has_a_span_dummy?(cell.row)
        @widths_by_column[cell.column] =
          [@widths_by_column[cell.column], cell.split_width.to_f].max
      end
    end

    @cells.each do |cell|
      next unless has_a_span_dummy?(cell.row)

      next if cell.is_a?(Cell::SpanDummy)

      if cell.colspan == 1
        @widths_by_column[cell.column] =
          [@widths_by_column[cell.column], cell.split_width.to_f].max
      else
        current_width_of_spanned_cells =
          @widths_by_column.to_a[cell.column..(cell.column + cell.colspan - 1)]
                           .collect { |_key, value| value }.inject(0, :+)

        update_hash = ((cell.split_width.to_f - current_width_of_spanned_cells) >
          Prawn::FLOAT_PRECISION)

        if update_hash
          width_per_column = cell.split_width.to_f / cell.colspan
          cell.colspan.times do |i|
            @widths_by_column[cell.column + i] = width_per_column
          end
        end
      end
    end

    @widths_by_column.sort_by { |col, _| col }.map { |_, w| w }
  end
end
