import React, { useState } from 'react';
import { Plus, Edit2, Trash2, Search, X, Eye, Globe, EyeOff, Upload } from 'lucide-react';
import { ContentItem } from '../../services/contentSeedData';
import { loadContent, saveContent, subscribeToContent, getContentLoadState, reloadContent } from '../../services/contentStore';
import { syncAllContentItems, syncLiveContentItem, uploadContentThumbnail, insertActivityLog } from '../../services/realDb';

export const ContentManager: React.FC = () => {
  const [items, setItems] = useState<ContentItem[]>(() => loadContent());
  const [contentLoadState, setContentLoadState] = useState(getContentLoadState());

  React.useEffect(() => subscribeToContent(() => {
    setItems(loadContent());
    setContentLoadState(getContentLoadState());
  }), []);

  const [searchQuery, setSearchQuery] = useState('');
  const [typeFilter, setTypeFilter] = useState('all');
  const [editingItem, setEditingItem] = useState<ContentItem | null>(null);
  const [previewItem, setPreviewItem] = useState<ContentItem | null>(null);
  const [isAddModalOpen, setIsAddModalOpen] = useState(false);
  const [tagsInput, setTagsInput] = useState('');
  const [uploadingThumb, setUploadingThumb] = useState(false);
  const [thumbUploadMsg, setThumbUploadMsg] = useState<string | null>(null);

  // Form State for Add / Edit
  const [formData, setFormData] = useState<Partial<ContentItem>>({
    title: '',
    type: 'exercise',
    language: 'English',
    durationMinutes: 5,
    url: '',
    thumbnail: 'https://images.unsplash.com/photo-1506126613408-eca07ce68773?w=500&auto=format&fit=crop&q=80',
    tags: ['breathing', 'stress-relief'],
    targetStressLevel: ['High', 'Moderate'],
    description: '',
    isActive: true
  });

  const saveItemsToStorage = async (updated: ContentItem[]): Promise<boolean> => {
    const synced = await syncAllContentItems(updated);
    if (!synced) {
      alert('Content could not be saved to Supabase. Please check your connection and permissions, then try again.');
      return false;
    }
    saveContent(updated);
    setItems(updated);
    return true;
  };

  const handleDelete = async (id: string) => {
    const deletedItem = items.find((i) => i.id === id);
    if (!deletedItem || !confirm('Are you sure you want to remove this item from the student wellness library?')) return;
    const deleted = await syncLiveContentItem(deletedItem, true);
    if (!deleted) {
      alert('The content item could not be removed from the active library. Please try again.');
      return;
    }
    const updated = items.filter((i) => i.id !== id);
    saveContent(updated);
    setItems(updated);
    void insertActivityLog(`Admin archived content item "${deletedItem.title}" (${deletedItem.id})`, 'system');
  };

  const handleTogglePublish = async (item: ContentItem) => {
    const nextActive = item.isActive === false;
    const updatedItem: ContentItem = { ...item, isActive: nextActive };
    const saved = await syncLiveContentItem(updatedItem, false);
    if (!saved) {
      alert('Could not update publication status in Supabase. Please try again.');
      return;
    }
    const updated = items.map((i) => (i.id === item.id ? updatedItem : i));
    saveContent(updated);
    setItems(updated);
    void insertActivityLog(
      `Admin ${nextActive ? 'published' : 'unpublished'} content "${item.title}" (${item.id})`,
      'system'
    );
  };

  const handleThumbnailUpload = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    setUploadingThumb(true);
    setThumbUploadMsg(null);
    const { url, error } = await uploadContentThumbnail(file);
    setUploadingThumb(false);
    if (error || !url) {
      setThumbUploadMsg(error || 'Upload failed. You can paste an image URL instead.');
      return;
    }
    setFormData((prev) => ({ ...prev, thumbnail: url }));
    setThumbUploadMsg('Thumbnail uploaded to Supabase Storage.');
  };

  const handleOpenAdd = () => {
    setFormData({
      title: '',
      type: 'exercise',
      language: 'English',
      durationMinutes: 5,
      url: 'https://www.youtube.com/embed/',
      thumbnail: 'https://images.unsplash.com/photo-1506126613408-eca07ce68773?w=500&auto=format&fit=crop&q=80',
      tags: ['breathing', 'relaxation'],
      targetStressLevel: ['High', 'Moderate'],
      description: '',
      isActive: true
    });
    setTagsInput('breathing, relaxation');
    setThumbUploadMsg(null);
    setEditingItem(null);
    setIsAddModalOpen(true);
  };

  const handleOpenEdit = (item: ContentItem) => {
    setEditingItem(item);
    setFormData({ ...item, isActive: item.isActive !== false });
    setTagsInput((item.tags || []).join(', '));
    setThumbUploadMsg(null);
    setIsAddModalOpen(true);
  };

  const handleFormSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!formData.title || !formData.url) {
      alert('Please provide a title and URL.');
      return;
    }

    if (!formData.url.startsWith('https://')) {
      alert('Validation Error: The URL must be secure and start with https://');
      return;
    }

    const parsedTags = tagsInput
      .split(',')
      .map((t) => t.trim().toLowerCase())
      .filter(Boolean);

    const targetStressLevel = (formData.targetStressLevel && formData.targetStressLevel.length > 0)
      ? formData.targetStressLevel
      : ['Moderate'];

    const itemPayload = {
      ...formData,
      tags: parsedTags,
      targetStressLevel
    };

    if (editingItem) {
      const updated = items.map((i) => (i.id === editingItem.id ? ({ ...i, ...itemPayload } as ContentItem) : i));
      const saved = await saveItemsToStorage(updated);
      if (!saved) return;
      void insertActivityLog(`Admin updated content "${itemPayload.title}" (${editingItem.id})`, 'system');
    } else {
      const newItem: ContentItem = {
        ...itemPayload,
        id: `cnt-${Date.now()}`
      } as ContentItem;
      const saved = await saveItemsToStorage([newItem, ...items]);
      if (!saved) return;
      void insertActivityLog(`Admin created content "${newItem.title}" (${newItem.id})`, 'system');
    }

    setIsAddModalOpen(false);
  };

  const filteredItems = items.filter((i) => {
    const matchesType = typeFilter === 'all' || i.type === typeFilter;
    const matchesSearch = i.title.toLowerCase().includes(searchQuery.toLowerCase()) ||
      i.tags.some((t) => t.toLowerCase().includes(searchQuery.toLowerCase()));
    return matchesType && matchesSearch;
  });

  return (
    <div className="space-y-4 font-sans select-none">
      {/* Header & Controls */}
      <div className="flex flex-col sm:flex-row items-start sm:items-center justify-between gap-3 pb-3 border-b border-[#E8E2D5]">
        <div>
          <h3 className="text-lg font-bold text-[#315F56]" style={{ fontFamily: "'Plus Jakarta Sans', sans-serif" }}>
            Module 6 Library Management (Content CRUD)
          </h3>
          <p className="text-xs text-[#7B928C]">
            Add, update, and manage wellness multimedia content accessible to students.
          </p>
        </div>

        <button
          onClick={handleOpenAdd}
          className="px-4 py-2 bg-[#315F56] hover:bg-[#264A43] text-white text-xs font-bold rounded-2xl flex items-center gap-1.5 shadow-sm transition-all"
        >
          <Plus size={15} />
          <span>Add Content Item</span>
        </button>
      </div>

      {/* Filter and Search Bar */}
      <div className="flex flex-col sm:flex-row items-center gap-3">
        <div className="relative flex-1 w-full">
          <Search size={15} className="absolute left-3.5 top-1/2 -translate-y-1/2 text-[#8EA39C]" />
          <input
            type="text"
            placeholder="Search by title or tags..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
            className="w-full pl-9 pr-4 py-2 bg-white border border-[#D5E3DB] rounded-2xl text-xs text-[#2C3E3A] focus:outline-none focus:border-[#315F56]"
          />
        </div>

        <select
          value={typeFilter}
          onChange={(e) => setTypeFilter(e.target.value)}
          className="px-3 py-2 bg-white border border-[#D5E3DB] rounded-2xl text-xs font-semibold text-[#2C3E3A] focus:outline-none focus:border-[#315F56]"
        >
          <option value="all">All Types</option>
          <option value="exercise">Exercise</option>
          <option value="recitation">Recitation</option>
          <option value="music">Music</option>
          <option value="story">Story</option>
          <option value="video">Video</option>
        </select>
      </div>

      {/* Content Table */}
      <div className="bg-white rounded-3xl border border-[#E5EFE8] overflow-hidden shadow-xs">
        <table className="w-full text-left text-xs">
          <thead className="bg-[#FAF5EC] border-b border-[#E8E2D5] text-[#6B7F7A] font-bold">
            <tr>
              <th className="p-3.5">Title</th>
              <th className="p-3.5">Type</th>
              <th className="p-3.5">Duration</th>
              <th className="p-3.5">Language</th>
              <th className="p-3.5">Status</th>
              <th className="p-3.5">Target Stress</th>
              <th className="p-3.5 text-right">Actions</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-[#E5EFE8]">
            {contentLoadState === 'loading' ? (
              <tr><td colSpan={7} className="p-8 text-center text-xs text-[#7B928C]">Loading wellness content from Supabase...</td></tr>
            ) : contentLoadState === 'error' ? (
              <tr><td colSpan={7} className="p-8 text-center text-xs text-[#9A6A50]">
                Unable to load the wellness library. <button onClick={() => { void reloadContent(); }} className="font-bold underline">Retry</button>
              </td></tr>
            ) : filteredItems.length === 0 ? (
              <tr><td colSpan={7} className="p-8 text-center text-xs text-[#7B928C]">
                {items.length === 0 ? 'No wellness content has been published yet. Add the first item when you are ready.' : 'No items match your search or selected filter.'}
              </td></tr>
            ) : filteredItems.map((item) => (
              <tr key={item.id} className="hover:bg-[#F9FCFA] transition-colors">
                <td className="p-3.5">
                  <div className="flex items-center gap-2.5">
                    <img src={item.thumbnail} alt="" className="w-10 h-7 object-cover rounded-md" />
                    <div>
                      <p className="font-bold text-[#2C3E3A] line-clamp-1">{item.title}</p>
                      <p className="text-[10px] text-[#7B928C] truncate max-w-xs">{item.description}</p>
                    </div>
                  </div>
                </td>
                <td className="p-3.5">
                  <span className="capitalize px-2 py-0.5 rounded-full text-[10px] font-bold bg-[#EAF1E8] text-[#315F56]">
                    {item.type}
                  </span>
                </td>
                <td className="p-3.5 font-medium text-[#7B928C]">
                  {item.durationMinutes} mins
                </td>
                <td className="p-3.5 text-[#4F6862] font-medium">
                  {item.language}
                </td>
                <td className="p-3.5">
                  <span className={`px-2 py-0.5 rounded-full text-[10px] font-bold ${item.isActive !== false ? 'bg-[#EAF1E8] text-[#315F56]' : 'bg-[#FAECE8] text-[#A9473F]'}`}>
                    {item.isActive !== false ? 'Published' : 'Unpublished'}
                  </span>
                </td>
                <td className="p-3.5">
                  <div className="flex gap-1 flex-wrap">
                    {item.targetStressLevel.map((lvl) => (
                      <span key={lvl} className="text-[9px] font-bold px-1.5 py-0.2 rounded bg-gray-100 text-gray-700">
                        {lvl}
                      </span>
                    ))}
                  </div>
                </td>
                <td className="p-3.5 text-right">
                  <div className="flex items-center justify-end gap-1.5">
                    <button
                      onClick={() => setPreviewItem(item)}
                      className="p-1.5 hover:bg-[#EAF1E8] text-[#315F56] rounded-lg transition-colors"
                      title="Preview Content"
                    >
                      <Eye size={14} />
                    </button>
                    <button
                      onClick={() => handleTogglePublish(item)}
                      className="p-1.5 hover:bg-[#EAF1E8] text-[#315F56] rounded-lg transition-colors"
                      title={item.isActive !== false ? 'Unpublish Item' : 'Publish Item'}
                    >
                      {item.isActive !== false ? <EyeOff size={14} /> : <Globe size={14} />}
                    </button>
                    <button
                      onClick={() => handleOpenEdit(item)}
                      className="p-1.5 hover:bg-[#EAF1E8] text-[#315F56] rounded-lg transition-colors"
                      title="Edit Item"
                    >
                      <Edit2 size={14} />
                    </button>
                    <button
                      onClick={() => handleDelete(item.id)}
                      className="p-1.5 hover:bg-[#FAECE8] text-[#E88E83] rounded-lg transition-colors"
                      title="Archive / Remove Item"
                    >
                      <Trash2 size={14} />
                    </button>
                  </div>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>

      {/* Add / Edit Modal */}
      {isAddModalOpen && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/50 backdrop-blur-xs animate-fadeIn">
          <div className="bg-[#FAF5EC] w-full max-w-lg rounded-3xl p-6 shadow-2xl border border-[#D5E3DB] max-h-[90vh] overflow-y-auto">
            <div className="flex justify-between items-center border-b border-[#E2EBE5] pb-3 mb-4">
              <h4 className="text-base font-bold text-[#315F56]">
                {editingItem ? 'Edit Content Item' : 'Add New Wellness Content'}
              </h4>
              <button onClick={() => setIsAddModalOpen(false)}>
                <X size={18} className="text-[#7B928C]" />
              </button>
            </div>

            <form onSubmit={handleFormSubmit} className="space-y-3.5 text-xs">
              <div>
                <label className="block font-bold text-[#2C3E3A] mb-1">Content Title</label>
                <input
                  type="text"
                  required
                  value={formData.title}
                  onChange={(e) => setFormData({ ...formData, title: e.target.value })}
                  placeholder="e.g. 4-7-8 Breathing Technique"
                  className="w-full p-2.5 rounded-xl border border-[#D5E3DB] bg-white text-[#2C3E3A] focus:outline-none focus:border-[#315F56]"
                />
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="block font-bold text-[#2C3E3A] mb-1">Content Type</label>
                  <select
                    value={formData.type}
                    onChange={(e) => setFormData({ ...formData, type: e.target.value as any })}
                    className="w-full p-2.5 rounded-xl border border-[#D5E3DB] bg-white"
                  >
                    <option value="exercise">Exercise</option>
                    <option value="recitation">Recitation</option>
                    <option value="music">Music</option>
                    <option value="story">Story</option>
                    <option value="video">Video</option>
                  </select>
                </div>

                <div>
                  <label className="block font-bold text-[#2C3E3A] mb-1">Language</label>
                  <select
                    value={formData.language}
                    onChange={(e) => setFormData({ ...formData, language: e.target.value as any })}
                    className="w-full p-2.5 rounded-xl border border-[#D5E3DB] bg-white"
                  >
                    <option value="English">English</option>
                    <option value="Urdu">Urdu</option>
                    <option value="Roman Urdu">Roman Urdu</option>
                    <option value="Arabic">Arabic</option>
                  </select>
                </div>
              </div>

              <div>
                <label className="block font-bold text-[#2C3E3A] mb-1">URL (YouTube Embed or Audio Link)</label>
                <input
                  type="text"
                  required
                  value={formData.url}
                  onChange={(e) => setFormData({ ...formData, url: e.target.value })}
                  placeholder="https://www.youtube.com/embed/..."
                  className="w-full p-2.5 rounded-xl border border-[#D5E3DB] bg-white font-mono text-[11px]"
                />
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="block font-bold text-[#2C3E3A] mb-1">Duration (Minutes)</label>
                  <input
                    type="number"
                    min="1"
                    max="120"
                    value={formData.durationMinutes}
                    onChange={(e) => setFormData({ ...formData, durationMinutes: parseInt(e.target.value, 10) })}
                    className="w-full p-2.5 rounded-xl border border-[#D5E3DB] bg-white"
                  />
                </div>
                <div>
                  <label className="block font-bold text-[#2C3E3A] mb-1">Thumbnail URL or Upload</label>
                  <input
                    type="text"
                    value={formData.thumbnail}
                    onChange={(e) => setFormData({ ...formData, thumbnail: e.target.value })}
                    className="w-full p-2.5 rounded-xl border border-[#D5E3DB] bg-white text-[11px]"
                  />
                  <label className="mt-1.5 inline-flex items-center gap-1.5 px-2.5 py-1 rounded-lg bg-[#EAF1E8] text-[#315F56] font-bold cursor-pointer hover:bg-[#DCE8DF]">
                    <Upload size={12} />
                    <span>{uploadingThumb ? 'Uploading...' : 'Upload Image'}</span>
                    <input type="file" accept="image/*" onChange={handleThumbnailUpload} className="hidden" disabled={uploadingThumb} />
                  </label>
                  {thumbUploadMsg && <p className="text-[10px] text-[#617B74] mt-1">{thumbUploadMsg}</p>}
                </div>
              </div>

              <div>
                <label className="block font-bold text-[#2C3E3A] mb-1">Tags (Comma Separated)</label>
                <input
                  type="text"
                  value={tagsInput}
                  onChange={(e) => setTagsInput(e.target.value)}
                  placeholder="breathing, anxiety, sleep, focus"
                  className="w-full p-2.5 rounded-xl border border-[#D5E3DB] bg-white text-xs"
                />
              </div>

              <div>
                <label className="block font-bold text-[#2C3E3A] mb-1">Target Stress Levels</label>
                <div className="flex gap-4">
                  {(['Low', 'Moderate', 'High'] as const).map((lvl) => (
                    <label key={lvl} className="flex items-center gap-1.5 text-xs font-semibold text-[#2C3E3A] cursor-pointer">
                      <input
                        type="checkbox"
                        checked={formData.targetStressLevel?.includes(lvl)}
                        onChange={(e) => {
                          const current = formData.targetStressLevel || [];
                          const next = e.target.checked ? [...current, lvl] : current.filter((l) => l !== lvl);
                          setFormData({ ...formData, targetStressLevel: next });
                        }}
                        className="rounded accent-[#315F56] w-3.5 h-3.5"
                      />
                      <span>{lvl}</span>
                    </label>
                  ))}
                </div>
              </div>

              <div>
                <label className="block font-bold text-[#2C3E3A] mb-1">Brief Description</label>
                <textarea
                  rows={2}
                  value={formData.description}
                  onChange={(e) => setFormData({ ...formData, description: e.target.value })}
                  className="w-full p-2.5 rounded-xl border border-[#D5E3DB] bg-white"
                />
              </div>

              <label className="flex items-center gap-2 text-xs font-semibold text-[#2C3E3A] cursor-pointer">
                <input
                  type="checkbox"
                  checked={formData.isActive !== false}
                  onChange={(e) => setFormData({ ...formData, isActive: e.target.checked })}
                  className="rounded accent-[#315F56] w-3.5 h-3.5"
                />
                <span>Published (visible in Student Content Library)</span>
              </label>

              <button
                type="submit"
                className="w-full py-3 bg-[#315F56] hover:bg-[#264A43] text-white font-bold rounded-2xl shadow-sm mt-2 transition-all"
              >
                {editingItem ? 'Save Changes' : 'Save Content Item'}
              </button>
            </form>
          </div>
        </div>
      )}

      {/* Preview Modal */}
      {previewItem && (
        <div className="fixed inset-0 z-50 flex items-center justify-center p-4 bg-black/50 backdrop-blur-xs">
          <div className="bg-[#FAF5EC] w-full max-w-md rounded-3xl p-6 shadow-2xl border border-[#D5E3DB] space-y-3 text-xs">
            <div className="flex justify-between items-center border-b border-[#E2EBE5] pb-2">
              <h4 className="text-base font-bold text-[#315F56]">Content Preview</h4>
              <button onClick={() => setPreviewItem(null)}>
                <X size={18} className="text-[#7B928C]" />
              </button>
            </div>
            {previewItem.thumbnail && (
              <img src={previewItem.thumbnail} alt={previewItem.title} className="w-full h-40 object-cover rounded-2xl border border-[#D5E3DB]" />
            )}
            <p className="text-sm font-extrabold text-[#2C3E3A]">{previewItem.title}</p>
            <p className="text-[11px] font-semibold text-[#617B74]">
              {previewItem.type.toUpperCase()} • {previewItem.language} • {previewItem.durationMinutes} min • {previewItem.isActive !== false ? 'Published' : 'Unpublished'}
            </p>
            {previewItem.description && <p className="text-[#2C3E3A] leading-relaxed">{previewItem.description}</p>}
            <a href={previewItem.url} target="_blank" rel="noreferrer" className="inline-block text-[#315F56] font-bold underline break-all">
              Open Media URL
            </a>
          </div>
        </div>
      )}
    </div>
  );
};
