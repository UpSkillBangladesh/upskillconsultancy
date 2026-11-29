/// Curriculum data models for UpSkill Consultancy programs.
/// Populated dynamically via Wix CMS API (ProgramCurriculum / OnlinePrograms).
class ProgramStepModel {
  final String id;
  final String title;
  final String videoUrl;
  final String reviewVideoUrl;
  final String videoDuration;
  final String notes;
  final String description;
  final String moduleName;
  final int order;
  final String pdfName;
  final String pdfUrl;
  final String pdfSize;
  final String? codeSnippet;
  final String? keyTakeaway;
  final String type;

  const ProgramStepModel({
    required this.id,
    required this.title,
    required this.videoUrl,
    this.reviewVideoUrl = '',
    required this.videoDuration,
    required this.notes,
    this.description = '',
    this.moduleName = '',
    this.order = 1,
    required this.pdfName,
    this.pdfUrl = '',
    required this.pdfSize,
    this.codeSnippet,
    this.keyTakeaway,
    this.type = 'VIDEO',
  });

  String get mainVideoUrl => videoUrl;

  static String resolveVideoUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('wix:video://v1/')) {
      final parts = trimmed.replaceFirst('wix:video://v1/', '').split('/');
      if (parts.isNotEmpty && parts.first.isNotEmpty) {
        return 'https://video.wixstatic.com/video/${parts.first}/1080p/mp4/file.mp4';
      }
    }
    final wixFileMatch = RegExp(r'https:\/\/video\.wixstatic\.com\/video\/([a-zA-Z0-9_]+)\/file').firstMatch(trimmed);
    if (wixFileMatch != null) {
      final id = wixFileMatch.group(1);
      return 'https://video.wixstatic.com/video/$id/1080p/mp4/file.mp4';
    }
    return trimmed;
  }

  factory ProgramStepModel.fromJson(Map<String, dynamic> json, [int fallbackOrder = 1]) {
    final rawMain = (json['mainVideoUrl'] ?? json['videoUrl'] ?? '').toString();
    final rawReview = (json['reviewVideoUrl'] ?? '').toString();
    final desc = (json['description'] ?? '').toString();
    final rawNotes = (json['notes'] ?? '').toString();
    final parsedOrder = (json['order'] is num) ? (json['order'] as num).toInt() : fallbackOrder;
    final resolvedMain = resolveVideoUrl(rawMain);
    final resolvedReview = resolveVideoUrl(rawReview);

    final rawType = (json['type'] ?? json['stepType'] ?? (resolvedMain.isNotEmpty ? 'VIDEO' : 'ARTICLE')).toString().toUpperCase();

    return ProgramStepModel(
      id: (json['_id'] ?? json['id'] ?? 'step_$parsedOrder').toString(),
      title: (json['title'] ?? json['name'] ?? 'Class $parsedOrder').toString(),
      videoUrl: resolvedMain,
      reviewVideoUrl: resolvedReview,
      videoDuration: (json['duration'] ?? json['videoDuration'] ?? '').toString(),
      notes: rawNotes.isNotEmpty ? rawNotes : desc,
      description: desc.isNotEmpty ? desc : rawNotes,
      moduleName: (json['moduleName'] ?? '').toString(),
      order: parsedOrder,
      pdfName: (json['pdfName'] ?? '').toString(),
      pdfUrl: (json['pdfUrl'] ?? '').toString(),
      pdfSize: (json['pdfSize'] ?? '').toString(),
      codeSnippet: json['codeSnippet']?.toString(),
      keyTakeaway: json['keyTakeaway']?.toString(),
      type: rawType,
    );
  }
}

class ProgramModuleModel {
  final String id;
  final String title;
  final bool isOverview;
  final List<ProgramStepModel> steps;

  const ProgramModuleModel({
    required this.id,
    required this.title,
    this.isOverview = false,
    required this.steps,
  });

  factory ProgramModuleModel.fromJson(Map<String, dynamic> json) {
    final rawSteps = json['steps'];
    final List<ProgramStepModel> parsedSteps = [];
    if (rawSteps is List) {
      for (final s in rawSteps) {
        if (s is Map<String, dynamic>) {
          parsedSteps.add(ProgramStepModel.fromJson(s));
        }
      }
    }
    return ProgramModuleModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? json['name'] ?? '').toString(),
      isOverview: json['isOverview'] == true,
      steps: parsedSteps,
    );
  }
}

/// Fallback catalog generator for offline or network-resilient experience
class CourseCurriculumCatalog {
  static const List<String> sampleVideoUrls = [
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerBlazes.mp4',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerEscapes.mp4',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerFun.mp4',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerJoyBlazes.mp4',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ForBiggerMeltdowns.mp4',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/TearsOfSteel.mp4',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/ElephantsDream.mp4',
    'https://video.wixstatic.com/video/48dcd0_29431c4441fd4cdeb6cb910f5272a2fe/1080p/mp4/file.mp4',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/Sintel.mp4',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/SubaruOutbackOnStreetAndDirt.mp4',
    'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/WeAreGoingOnBullrun.mp4',
  ];

  static String getVideoUrlForIndex(int index) {
    if (index < 0) return sampleVideoUrls.first;
    return sampleVideoUrls[index % sampleVideoUrls.length];
  }

  static String get sampleVideoUrl => sampleVideoUrls.first;

  static List<ProgramModuleModel> getDefaultAiEngineeringCurriculum() {
    final List<Map<String, dynamic>> rawClasses = [
      {
        'title': 'Class 1: Environment Setup & Python Foundations',
        'desc': 'Setting up Conda environments, JupyterLab, VS Code, and mastering modern Python for data engineering.',
        'code': 'import sys\nimport platform\nprint(f"Python {platform.python_version()} on {sys.platform}")',
      },
      {
        'title': 'Class 2: Python Advanced Data Structures & OOP',
        'desc': 'Deep dive into Python object-oriented programming, dataclasses, generators, and memory optimization.',
        'code': 'from dataclasses import dataclass\n\n@dataclass\nclass AIModel:\n    name: str\n    parameters: int',
      },
      {
        'title': 'Class 3: NumPy & Vectorized Computations',
        'desc': 'High-performance tensor manipulation, broadcasting, multidimensional array slicing, and vector algebra.',
        'code': 'import numpy as np\nv = np.random.randn(3, 4)\nprint(np.dot(v, v.T))',
      },
      {
        'title': 'Class 4: Pandas & Exploratory Data Analysis',
        'desc': 'Data wrangling, groupby aggregations, time-series parsing, and handling missing values with Pandas.',
        'code': 'import pandas as pd\ndf = pd.DataFrame({"metric": [1.2, 3.4, 2.8]})\nprint(df.describe())',
      },
      {
        'title': 'Class 5: Data Preprocessing & Feature Engineering',
        'desc': 'One-hot encoding, StandardScaler, Outlier rejection, and scikit-learn preprocessing pipelines.',
        'code': 'from sklearn.preprocessing import StandardScaler\nscaler = StandardScaler()',
      },
      {
        'title': 'Class 6: Mathematics for Machine Learning: Linear Algebra & Calculus',
        'desc': 'Eigenvalues, Singular Value Decomposition (SVD), Gradients, and partial derivatives for optimization.',
        'code': 'import numpy as np\nA = np.array([[2, 1], [1, 2]])\nw, v = np.linalg.eig(A)',
      },
      {
        'title': 'Class 7: Classical Machine Learning: Regression Models',
        'desc': 'Linear, Ridge, Lasso, and ElasticNet regression with cross-validation and hyperparameter tuning.',
        'code': 'from sklearn.linear_model import Ridge\nmodel = Ridge(alpha=1.0)',
      },
      {
        'title': 'Class 8: Classification Models & Evaluation Metrics',
        'desc': 'Logistic Regression, Support Vector Machines (SVM), ROC-AUC curves, Precision, and Recall.',
        'code': 'from sklearn.metrics import classification_report\nprint(classification_report(y_true, y_pred))',
      },
      {
        'title': 'Class 9: Ensemble Learning: Random Forests & XGBoost',
        'desc': 'Bagging vs Boosting, Gradient Boosted Decision Trees, LightGBM, and Kaggle contest winning techniques.',
        'code': 'import xgboost as xgb\nclf = xgb.XGBClassifier(n_estimators=100)',
      },
      {
        'title': 'Class 10: Deep Learning Foundations: Perceptrons & Neural Networks',
        'desc': 'Activation functions (ReLU, GELU, Softmax), forward pass, backpropagation, and loss functions.',
        'code': 'def relu(x):\n    return np.maximum(0, x)',
      },
      {
        'title': 'Class 11: PyTorch & Tensor Computations',
        'desc': 'PyTorch Autograd, custom nn.Module architecture, DataLoader, and CUDA GPU acceleration.',
        'code': 'import torch\nx = torch.randn(3, requires_grad=True)\ny = x * 2\ny.backward(torch.ones(3))',
      },
      {
        'title': 'Class 12: Convolutional Neural Networks (CNNs) & Computer Vision',
        'desc': 'Kernels, feature maps, pooling layers, ResNet architectures, and OpenCV image processing.',
        'code': 'import torch.nn as nn\nconv = nn.Conv2d(in_channels=3, out_channels=16, kernel_size=3)',
      },
      {
        'title': 'Class 13: Transfer Learning & Vision Transformers (ViT)',
        'desc': 'Fine-tuning pretrained ImageNet weights, Attention in Computer Vision, and real-time inference.',
        'code': 'import torchvision.models as models\nresnet = models.resnet50(pretrained=True)',
      },
      {
        'title': 'Class 14: Recurrent Neural Networks & LSTMs for Sequences',
        'desc': 'Handling vanishing gradients, hidden states, sequence-to-sequence modelling, and time series forecasting.',
        'code': 'lstm = nn.LSTM(input_size=10, hidden_size=20, num_layers=2)',
      },
      {
        'title': 'Class 15: Transformer Architecture & Attention Mechanism',
        'desc': 'Scaled dot-product attention, multi-head self-attention, positional encoding, and Transformer blocks.',
        'code': 'attn = nn.MultiheadAttention(embed_dim=128, num_heads=4)',
      },
      {
        'title': 'Class 16: Natural Language Processing with Hugging Face',
        'desc': 'Tokenizers, Transformers library, Bert-base fine-tuning, and text classification workflows.',
        'code': 'from transformers import AutoTokenizer\ntokenizer = AutoTokenizer.from_pretrained("bert-base-uncased")',
      },
      {
        'title': 'Class 17: Large Language Models (LLMs) & Prompt Engineering',
        'desc': 'Zero-shot, few-shot prompting, Chain of Thought (CoT), temperature sampling, and token economics.',
        'code': '# OpenAI / Anthropic Prompt Template\nsystem_prompt = "You are an expert AI mentor."',
      },
      {
        'title': 'Class 18: Retrieval-Augmented Generation (RAG) Architecture',
        'desc': 'Document chunking, dense vector retrieval, semantic search, hybrid re-ranking, and context injection.',
        'code': 'from langchain.text_splitter import RecursiveCharacterTextSplitter',
      },
      {
        'title': 'Class 19: Vector Databases & Embeddings (Pinecone, ChromaDB)',
        'desc': 'Index types (HNSW, IVF), cosine similarity, hybrid sparse-dense indexes, and vector store querying.',
        'code': 'import chromadb\nclient = chromadb.Client()\ncollection = client.create_collection("course_docs")',
      },
      {
        'title': 'Class 20: LangChain & AI Agent Frameworks',
        'desc': 'Tool calling, ReAct loops, multi-agent collaboration, memory managers, and conversational bots.',
        'code': 'from langchain.agents import AgentExecutor, create_openai_tools_agent',
      },
      {
        'title': 'Class 21: Fine-tuning LLMs (LoRA & QLoRA)',
        'desc': 'Parameter-Efficient Fine-Tuning (PEFT), 4-bit quantization, HuggingFace TRL, and training dataset curation.',
        'code': 'from peft import LoraConfig, get_peft_model\npeft_config = LoraConfig(r=8, lora_alpha=32)',
      },
      {
        'title': 'Class 22: Model Deployment with FastAPI & Docker',
        'desc': 'REST API endpoints, async inference, request validation with Pydantic, and containerization.',
        'code': 'from fastapi import FastAPI\napp = FastAPI()\n@app.get("/health")\ndef health(): return {"status": "ok"}',
      },
      {
        'title': 'Class 23: Cloud AI Architecture & MLOps Pipeline',
        'desc': 'CI/CD for machine learning, model registry (MLflow), monitoring drift, and AWS/GCP production setup.',
        'code': 'import mlflow\nmlflow.log_metric("val_loss", 0.142)',
      },
      {
        'title': 'Class 24: Capstone Project: End-to-End Enterprise AI Solution',
        'desc': 'Complete architectural review, final cohort presentation, production deployment, and graduation.',
        'code': '# UpSkill Consultancy AI Engineering Capstone\nprint("Cohort Graduation & Capstone Certification Complete!")',
      },
    ];

    final List<ProgramStepModel> steps = [];
    for (var i = 0; i < rawClasses.length; i++) {
      final c = rawClasses[i];
      final order = i + 1;
      steps.add(
        ProgramStepModel(
          id: 'step_ai_$order',
          title: c['title'] as String,
          videoUrl: getVideoUrlForIndex(i),
          reviewVideoUrl: getVideoUrlForIndex(i + 4),
          videoDuration: '${40 + (i * 3) % 25}m',
          notes: 'Detailed notes, code examples, and practice assignments for ${c['title']}.',
          description: c['desc'] as String,
          moduleName: 'Sunday New Batch - AI Engineering',
          order: order,
          pdfName: '${c['title']} - Lecture Slide Deck.pdf',
          pdfSize: '3.${(order % 7) + 2} MB',
          codeSnippet: c['code'] as String,
          keyTakeaway: 'Mastered foundational knowledge, hands-on architectural patterns, and production practices for ${c['title']}.',
          type: 'VIDEO',
        ),
      );
    }

    return [
      ProgramModuleModel(
        id: 'mod_sunday_batch',
        title: 'Sunday New Batch - AI Engineering',
        isOverview: true,
        steps: steps,
      ),
    ];
  }
}
